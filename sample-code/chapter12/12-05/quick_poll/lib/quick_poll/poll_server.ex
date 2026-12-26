defmodule QuickPoll.PollServer do
  @moduledoc "投票1件を受け持つプロセス。決まりは QuickPoll.Poll に任せる。"
  use GenServer, restart: :transient

  alias QuickPoll.Poll

  def start_link({name, poll}) do
    GenServer.start_link(__MODULE__, poll, name: name)
  end

  def vote(server, voter, option) do
    GenServer.call(server, {:vote, voter, option})
  end

  def results(server), do: GenServer.call(server, :results)

  @impl true
  def init(poll), do: {:ok, poll}

  @impl true
  def handle_call({:vote, voter, option}, _from, poll) do
    case Poll.vote(poll, voter, option) do
      {:ok, new_poll} -> {:reply, :ok, new_poll}
      {:error, reason} -> {:reply, {:error, reason}, poll}
    end
  end

  def handle_call(:results, _from, poll) do
    {:reply, Poll.results(poll), poll}
  end
end
