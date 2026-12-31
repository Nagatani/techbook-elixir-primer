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
    pid = start_supervised!({Counter, self()})
    Counter.add(pid, 3)
    # 届いたらすぐに進み、届かなければ失敗する
    assert_receive {:added, 3}
  end

  test "2回足すと、合計を知らせる" do
    pid = start_supervised!({Counter, self()})
    Counter.add(pid, 3)
    Counter.add(pid, 4)
    assert_receive {:added, 3}
    assert_receive {:added, 7}
  end
end
