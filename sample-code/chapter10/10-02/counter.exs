defmodule Counter do
  use GenServer

  # 使う側が呼ぶ関数（呼び出した側のプロセスで動く）
  def start_link(count), do: GenServer.start_link(__MODULE__, count)
  def add(pid, n), do: GenServer.call(pid, {:add, n})
  def value(pid), do: GenServer.call(pid, :value)

  # コールバック（サーバーのプロセスで動く）
  @impl true
  def init(count), do: {:ok, count}

  @impl true
  def handle_call({:add, n}, _from, count) do
    {:reply, :ok, count + n}
  end

  def handle_call(:value, _from, count) do
    {:reply, count, count}
  end
end

{:ok, pid} = Counter.start_link(0)
Counter.add(pid, 2)
Counter.add(pid, 3)
IO.puts("合計: #{Counter.value(pid)}")
