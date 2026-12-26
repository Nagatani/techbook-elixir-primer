defmodule Shop do
  # 外部サービスへの問い合わせの代わり
  def price(name) do
    Process.sleep(200)
    {name, String.length(name) * 300}
  end
end

names = ["カレー", "寿司", "ラーメン"]

measure = fn label, work ->
  {time, prices} = :timer.tc(work)
  IO.puts("#{label}: #{div(time, 1000)}ミリ秒")
  prices
end

measure.("1つずつ", fn -> Enum.map(names, &Shop.price/1) end)

prices =
  measure.("同時に", fn ->
    names
    |> Enum.map(fn name -> Task.async(fn -> Shop.price(name) end) end)
    |> Task.await_many()
  end)

IO.inspect(prices)
