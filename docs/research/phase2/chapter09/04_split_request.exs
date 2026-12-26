defmodule Stock do
  def start(count), do: spawn(fn -> loop(count) end)

  def left(pid), do: ask(pid, :left)
  def take(pid), do: ask(pid, :take)
  def buy(pid), do: ask(pid, :buy)

  defp ask(pid, request) do
    ref = make_ref()
    send(pid, {self(), ref, request})

    receive do
      {^ref, reply} -> reply
    end
  end

  defp loop(count) do
    receive do
      {from, ref, request} ->
        {reply, count} = handle(request, count)
        send(from, {ref, reply})
        loop(count)
    end
  end

  defp handle(:left, count), do: {count, count}
  defp handle(:take, count), do: {:ok, count - 1}

  # 確認と更新を、1通で済ませる
  defp handle(:buy, count) when count > 0, do: {:ok, count - 1}
  defp handle(:buy, count), do: {:sold_out, count}
end

# 2人が同時に仕事をし、両方の結果を待つ
both = fn work ->
  parent = self()
  for _ <- 1..2, do: spawn(fn -> send(parent, {:done, work.()}) end)

  for _ <- 1..2 do
    receive do
      {:done, result} -> result
    end
  end
end

stock = Stock.start(1)

results =
  both.(fn ->
    left = Stock.left(stock)
    # 確認してから買うまでの、わずかな時間
    Process.sleep(10)
    if left > 0, do: Stock.take(stock), else: :sold_out
  end)

IO.inspect(results, label: "2通に分ける")
IO.inspect(Stock.left(stock), label: "残り")

stock = Stock.start(1)
results = both.(fn -> Stock.buy(stock) end)
IO.inspect(Enum.sort(results), label: "1通にまとめる")
IO.inspect(Stock.left(stock), label: "残り")
