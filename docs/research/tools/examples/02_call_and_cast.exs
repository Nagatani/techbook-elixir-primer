Code.require_file("../lib/see.exs", __DIR__)

defmodule Tally do
  use GenServer
  @impl true
  def init(votes), do: {:ok, votes}
  @impl true
  def handle_cast({:vote, name}, votes) do
    {:noreply, Map.update(votes, name, 1, &(&1 + 1))}
  end

  @impl true
  def handle_call(:votes, _from, votes), do: {:reply, votes, votes}
end

# castには返事がなく、callには返事がある
events =
  See.messages(fn ->
    {:ok, pid} = GenServer.start_link(Tally, %{})
    GenServer.cast(pid, {:vote, "カレー"})
    GenServer.cast(pid, {:vote, "寿司"})
    GenServer.call(pid, :votes)
  end)

See.print(events)
IO.puts("")
IO.puts(See.mermaid(events))
