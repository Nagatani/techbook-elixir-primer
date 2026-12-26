defmodule QuickPoll do
  @moduledoc "利用する側が呼ぶ入り口。プロセスの探し方は、ここに隠す。"

  alias QuickPoll.{Poll, PollServer}

  @doc "投票を開く。`opts`は`QuickPoll.PollServer`に渡る。"
  def open(id, title, options, opts \\ []) when is_binary(id) do
    with {:ok, poll} <- Poll.new(title, options),
         {:ok, _pid} <- start_server(id, poll, opts) do
      :ok
    else
      # 専用のスーパーバイザーの中で起きた失敗として届く
      {:error, {:shutdown, {_, _, {:already_started, _pid}}}} ->
        {:error, :already_open}

      {:error, reason} ->
        {:error, reason}
    end
  end

  def vote(id, voter, option) do
    with {:ok, pid} <- find(id), do: PollServer.vote(pid, voter, option)
  end

  def results(id) do
    with {:ok, pid} <- find(id), do: {:ok, PollServer.results(pid)}
  end

  def close(id) do
    with {:ok, pid} <- find(id), do: PollServer.close(pid)
  end

  @doc "投票のプロセスを終わらせる。票も失われる。"
  def stop(id) do
    with {:ok, pid} <- find(id), do: GenServer.stop(pid)
  end

  @doc "idから、投票を受け持つプロセスを探す。"
  def find(id) do
    # Registry.lookup/2 は、終わった直後のプロセスを返すことがある。
    # GenServer.whereis/1 は、生きているかも確かめる
    case GenServer.whereis(name(id)) do
      nil -> {:error, :not_found}
      pid -> {:ok, pid}
    end
  end

  defp name(id), do: {:via, Registry, {QuickPoll.Registry, id}}

  # 投票ごとに専用のスーパーバイザーを挟む。
  # 再起動の回数の上限を、ほかの投票と共有しないため。
  defp start_server(id, poll, opts) do
    server = {PollServer, [poll: poll, name: name(id)] ++ opts}

    # 投票が正常に終わったら、専用のスーパーバイザーも終わる
    children = [Supervisor.child_spec(server, significant: true)]
    sup_opts = [strategy: :one_for_one, auto_shutdown: :any_significant]

    DynamicSupervisor.start_child(QuickPoll.PollSupervisor, %{
      id: id,
      type: :supervisor,
      restart: :temporary,
      start: {Supervisor, :start_link, [children, sup_opts]}
    })
  end
end
