defmodule Counter do
  use GenServer

  def start_link(count), do: GenServer.start_link(__MODULE__, count)
  def add(pid, n), do: GenServer.call(pid, {:add, n})
  def value(pid), do: GenServer.call(pid, :value)

  @impl true
  def init(count), do: {:ok, count}

  @impl true
  def handle_call({:add, n}, _from, count) when n < 0 do
    {:reply, {:error, :negative}, count}
  end

  def handle_call({:add, n}, _from, count), do: {:reply, :ok, count + n}
  def handle_call(:value, _from, count), do: {:reply, count, count}
end

{:ok, pid} = Counter.start_link(0)
IO.inspect(Counter.add(pid, 2))
IO.inspect(Counter.add(pid, -5))
IO.inspect(Counter.value(pid))
