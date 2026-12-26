Logger.configure(level: :none)

defmodule Tally do
  use GenServer

  def start_link(_arg) do
    GenServer.start_link(__MODULE__, nil, name: __MODULE__)
  end

  def add(option), do: GenServer.cast(__MODULE__, {:add, option})
  def votes, do: GenServer.call(__MODULE__, :votes)

  @impl true
  def init(_arg), do: {:ok, %{}}

  # 空の票が来ることは、考えていない
  @impl true
  def handle_cast({:add, option}, votes) when option != "" do
    {:noreply, Map.update(votes, option, 1, &(&1 + 1))}
  end

  @impl true
  def handle_call(:votes, _from, votes), do: {:reply, votes, votes}
end

{:ok, _sup} = Supervisor.start_link([Tally], strategy: :one_for_one)

Tally.add("寿司")
IO.inspect(Tally.votes(), label: "はじめ")

old = Process.whereis(Tally)
Tally.add("")
Process.sleep(50)
IO.inspect(Process.whereis(Tally) != old, label: "置き換わったか")

Tally.add("カレー")
IO.inspect(Tally.votes(), label: "立て直したあと")
