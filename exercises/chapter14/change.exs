# 課題3: Process.sleep/1 で待つのをやめ、知らせを待つテストに変える。
# 終わったら、2回足したときの知らせを確かめるテストを足す

ExUnit.start()

defmodule Counter do
  use GenServer

  def start_link(reporter),
    do: GenServer.start_link(__MODULE__, reporter)

  def add(pid, n), do: GenServer.cast(pid, {:add, n})
  def value(pid), do: GenServer.call(pid, :value)

  @impl true
  def init(reporter), do: {:ok, {reporter, 0}}

  # 足し終わったら、結果を知らせる
  @impl true
  def handle_cast({:add, n}, {reporter, count}) do
    send(reporter, {:added, count + n})
    {:noreply, {reporter, count + n}}
  end

  @impl true
  def handle_call(:value, _from, {_, count} = state) do
    {:reply, count, state}
  end
end

defmodule CounterTest do
  use ExUnit.Case, async: true

  test "足した結果を知らせる" do
    {:ok, pid} = Counter.start_link(self())
    Counter.add(pid, 3)
    Process.sleep(100)
    assert Counter.value(pid) == 3
  end
end
