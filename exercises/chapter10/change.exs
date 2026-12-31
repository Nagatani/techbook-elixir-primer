# 課題3: 0に戻す reset/1 を足す。返事は、戻す前の数にする

defmodule Counter do
  use GenServer

  def start_link(count), do: GenServer.start_link(__MODULE__, count)
  def add(pid, n), do: GenServer.call(pid, {:add, n})
  def value(pid), do: GenServer.call(pid, :value)

  @impl true
  def init(count), do: {:ok, count}

  @impl true
  def handle_call({:add, n}, _from, count) do
    {:reply, :ok, count + n}
  end

  def handle_call(:value, _from, count), do: {:reply, count, count}
end

{:ok, pid} = Counter.start_link(0)
Counter.add(pid, 5)
IO.inspect(Counter.value(pid), label: "いまの数")
# reset/1 を書いたら、次の2行の先頭の # を消す
# IO.inspect(Counter.reset(pid), label: "戻す前の数")
# IO.inspect(Counter.value(pid), label: "戻したあと")
