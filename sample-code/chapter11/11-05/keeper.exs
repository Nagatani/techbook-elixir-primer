Logger.configure(level: :none)

defmodule Keeper do
  use Agent

  # 預かるだけの、単純なプロセス
  def start_link(_) do
    Agent.start_link(fn -> 0 end, name: __MODULE__)
  end

  def load, do: Agent.get(__MODULE__, & &1)
  def save(count), do: Agent.update(__MODULE__, fn _ -> count end)
end

defmodule Counter do
  use GenServer

  def start_link(_) do
    GenServer.start_link(__MODULE__, nil, name: __MODULE__)
  end

  def add(n), do: GenServer.call(__MODULE__, {:add, n})

  # 預けた値から始める
  @impl true
  def init(_), do: {:ok, Keeper.load()}

  @impl true
  def handle_call({:add, n}, _from, count) do
    # 計算が済んでから預け、預けてから返事をする
    new_count = count + n
    Keeper.save(new_count)
    {:reply, new_count, new_count}
  end
end

children = [Keeper, Counter]
{:ok, _} = Supervisor.start_link(children, strategy: :rest_for_one)

IO.puts("1回目: #{Counter.add(10)}")
Process.exit(Process.whereis(Counter), :kill)
Process.sleep(50)
IO.puts("落ちたあと: #{Counter.add(5)}")
