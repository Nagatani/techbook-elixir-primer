defmodule Cart do
  # 計算は、プロセスを知らない普通の関数に置く
  def new, do: %{}
  def add(items, name, n), do: Map.update(items, name, n, &(&1 + n))
  def remove(items, name), do: Map.delete(items, name)
end

defmodule CartServer do
  use GenServer

  def start_link, do: GenServer.start_link(__MODULE__, nil)
  def add(pid, name, n), do: GenServer.call(pid, {:add, name, n})
  def remove(pid, name), do: GenServer.call(pid, {:remove, name})
  def items(pid), do: GenServer.call(pid, :items)

  @impl true
  def init(nil), do: {:ok, Cart.new()}

  @impl true
  def handle_call({:add, name, n}, _from, items) do
    {:reply, :ok, Cart.add(items, name, n)}
  end

  def handle_call({:remove, name}, _from, items) do
    {:reply, :ok, Cart.remove(items, name)}
  end

  def handle_call(:items, _from, items), do: {:reply, items, items}
end

{:ok, pid} = CartServer.start_link()
CartServer.add(pid, "りんご", 2)
CartServer.add(pid, "りんご", 1)
CartServer.add(pid, "みかん", 5)
CartServer.remove(pid, "みかん")
IO.inspect(CartServer.items(pid))
