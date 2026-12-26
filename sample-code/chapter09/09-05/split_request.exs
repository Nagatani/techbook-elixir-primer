Code.require_file("stock.ex", __DIR__)

both = fn work ->
  # 2人が同時に買い、両方の結果を待つ
  [Task.async(work), Task.async(work)]
  |> Task.await_many()
  |> Enum.sort()
end

stock = Stock.start(1)

IO.inspect(
  both.(fn ->
    left = Stock.ask(stock, :left)
    # 確認してから買うまでの、わずかな時間
    Process.sleep(10)
    if left > 0, do: Stock.ask(stock, :take), else: :sold_out
  end),
  label: "2通に分ける"
)

IO.puts("残り: #{Stock.ask(stock, :left)}")

stock = Stock.start(1)
IO.inspect(both.(fn -> Stock.ask(stock, :buy) end), label: "1通にまとめる")
IO.puts("残り: #{Stock.ask(stock, :left)}")
