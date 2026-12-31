defmodule Counter do
  use GenServer

  def start_link(count), do: GenServer.start_link(__MODULE__, count)
  def add(pid, n), do: GenServer.call(pid, {:add, n})
  def value(pid), do: GenServer.call(pid, :value)
  def reset(pid), do: GenServer.call(pid, :reset)

  @impl true
  def init(count), do: {:ok, count}

  @impl true
  def handle_call({:add, n}, _from, count) do
    {:reply, :ok, count + n}
  end

  def handle_call(:value, _from, count), do: {:reply, count, count}

  # 返事は戻す前の数、次の状態は 0
  def handle_call(:reset, _from, count), do: {:reply, count, 0}
end

{:ok, pid} = Counter.start_link(0)
Counter.add(pid, 5)
IO.inspect(Counter.value(pid), label: "いまの数")
IO.inspect(Counter.reset(pid), label: "戻す前の数")
IO.inspect(Counter.value(pid), label: "戻したあと")
