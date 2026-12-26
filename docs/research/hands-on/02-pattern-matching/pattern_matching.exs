defmodule Payment do
  def describe({:card, brand, amount}) when amount >= 10_000 do
    "#{brand}で高額の支払い: #{amount}円"
  end

  def describe({:card, brand, amount}), do: "#{brand}: #{amount}円"
  def describe({:cash, amount}), do: "現金: #{amount}円"
end

IO.puts(Payment.describe({:card, "VISA", 12_000}))
IO.puts(Payment.describe({:card, "JCB", 500}))
IO.puts(Payment.describe({:cash, 300}))

# どの節にも合わない値は、実行時のエラーになる
unknown = List.to_tuple([:point, 100])

try do
  Payment.describe(unknown)
rescue
  e in FunctionClauseError -> IO.puts("エラー: #{e.function}/#{e.arity}")
end
