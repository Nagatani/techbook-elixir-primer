defmodule QuickPoll do
  @moduledoc """
  画面から呼ぶ入り口。

  プロセスやデータベースをどう使うかは、呼ぶ側に見せない。
  """
  alias QuickPoll.{PollServer, Store}

  defdelegate change(attrs \\ %{}), to: Store
  defdelegate create(attrs), to: Store
  defdelegate list_recent(), to: Store

  def get(id), do: with_server(id, &{:ok, PollServer.get(&1)})

  @doc "投票する。待ち時間も含めた所要時間を、計測のイベントとして知らせる。"
  def vote(id, voter, option) do
    :telemetry.span([:quick_poll, :vote], %{poll_id: id}, fn ->
      result = with_server(id, &PollServer.vote(&1, voter, option))
      {result, %{poll_id: id, result: result_name(result)}}
    end)
  end

  def close(id), do: with_server(id, &PollServer.close/1)

  def subscribe(id),
    do: Phoenix.PubSub.subscribe(QuickPoll.PubSub, topic(id))

  def topic(id), do: "poll:" <> id

  @doc "受け持つプロセスを探し、いなければ起動する。"
  def ensure_started(id) do
    case GenServer.whereis(name(id)) do
      nil -> start_server(id)
      pid -> {:ok, pid}
    end
  end

  defp result_name(:ok), do: :ok
  defp result_name({:error, reason}), do: reason

  defp with_server(id, fun) do
    with {:ok, pid} <- ensure_started(id), do: fun.(pid)
  end

  # 既定では、ノードごとに名前を探す。
  # 複数のノードで動かすときに :global を選ぶと、全体で1つになる（第20章）
  defp name(id) do
    case Application.get_env(:quick_poll, :placement, :local) do
      :local -> {:via, Registry, {QuickPoll.Registry, id}}
      :global -> {:global, {QuickPoll, id}}
    end
  end

  # 再起動の回数の上限を、ほかの投票と共有しないように、専用の監視役を挟む
  defp start_server(id) do
    server =
      Supervisor.child_spec({PollServer, id: id, name: name(id)},
        significant: true
      )

    opts = [strategy: :one_for_one, auto_shutdown: :any_significant]

    result =
      DynamicSupervisor.start_child(QuickPoll.PollSupervisor, %{
        id: id,
        type: :supervisor,
        restart: :temporary,
        start: {Supervisor, :start_link, [[server], opts]}
      })

    case result do
      {:ok, sup} ->
        started_child(sup)

      # 同時に2人が開いたときは、先に起動したほうを使う
      {:error, {:shutdown, {_, _, {:already_started, pid}}}} ->
        {:ok, pid}
    end
  end

  defp started_child(sup) do
    case Supervisor.which_children(sup) do
      [{_, pid, _, _}] when is_pid(pid) ->
        {:ok, pid}

      # 投票が見つからず、サーバーが起動をやめた
      _ ->
        DynamicSupervisor.terminate_child(QuickPoll.PollSupervisor, sup)
        {:error, :not_found}
    end
  end
end
