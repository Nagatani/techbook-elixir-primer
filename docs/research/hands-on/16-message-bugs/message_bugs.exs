Logger.configure(level: :none)

# 1. 互いに返事を待ち合う
defmodule Friend do
  use GenServer
  @impl true
  def init(_), do: {:ok, nil}

  @impl true
  def handle_call({:ask, other}, _from, state) do
    # 相手も自分の返事を待っているので、進まない
    {:reply, GenServer.call(other, :hello, 200), state}
  end

  def handle_call(:hello, _from, state), do: {:reply, :hi, state}
end

{:ok, a} = GenServer.start(Friend, nil)
{:ok, b} = GenServer.start(Friend, nil)

ask = fn from, to ->
  Task.async(fn ->
    try do
      GenServer.call(from, {:ask, to})
    catch
      :exit, _ -> :failed
    end
  end)
end

results = Task.await_many([ask.(a, b), ask.(b, a)])
IO.inspect(results, label: "互いに待つ")

# 2. 自分自身に call する
defmodule Myself do
  use GenServer
  @impl true
  def init(_), do: {:ok, nil}
  @impl true
  def handle_call(:run, _from, state) do
    {:reply, GenServer.call(self(), :other), state}
  end
end

{:ok, me} = GenServer.start(Myself, nil)

try do
  GenServer.call(me, :run)
catch
  :exit, {{reason, _}, _} -> IO.inspect(reason, label: "自分を呼ぶ")
end

# 3. 2通に分けた依頼の間に、ほかの依頼が割り込む
{:ok, stock} = Agent.start_link(fn -> 1 end)

buy_in_two_steps = fn ->
  left = Agent.get(stock, & &1)
  Process.sleep(10)

  if left > 0 do
    Agent.update(stock, &(&1 - 1))
    :bought
  else
    :sold_out
  end
end

results =
  [buy_in_two_steps, buy_in_two_steps]
  |> Enum.map(&Task.async/1)
  |> Task.await_many()

IO.inspect(results, label: "1個を2人が購入")
IO.inspect(Agent.get(stock, & &1), label: "残り")

# 4. 確認と更新を1通にまとめる
{:ok, stock} = Agent.start_link(fn -> 1 end)

buy = fn ->
  Agent.get_and_update(stock, fn
    left when left > 0 -> {:bought, left - 1}
    left -> {:sold_out, left}
  end)
end

results = [buy, buy] |> Enum.map(&Task.async/1) |> Task.await_many()
IO.inspect(Enum.sort(results), label: "まとめた場合")
