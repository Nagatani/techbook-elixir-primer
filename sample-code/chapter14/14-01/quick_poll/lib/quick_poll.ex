defmodule QuickPoll do
  @moduledoc "使う側が呼ぶ入り口。プロセスの探し方は、ここに隠す。"

  alias QuickPoll.{Poll, PollServer, PollSupervisor}

  @doc "投票を開く。`opts`は`QuickPoll.PollServer`に渡る。"
  def open(id, title, options, opts \\ []) when is_binary(id) do
    with {:ok, poll} <- Poll.new(title, options),
         server = {PollServer, [name: name(id), poll: poll] ++ opts},
         {:ok, _} <- PollSupervisor.start_poll(id, server) do
      :ok
    else
      # 専用の監視役の中で起きた失敗として届く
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

  def find(id) do
    case GenServer.whereis(name(id)) do
      nil -> {:error, :not_found}
      pid -> {:ok, pid}
    end
  end

  defp name(id), do: {:via, Registry, {QuickPoll.Registry, id}}
end
