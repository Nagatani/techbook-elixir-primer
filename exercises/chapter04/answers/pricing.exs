defmodule Pricing do
  # 割引の計算を、関数として受け取る
  def total(prices, discount) do
    prices
    |> Enum.sum()
    |> discount.()
  end

  # 割引率を受け取り、「割引をする関数」を返す
  def rate(percent), do: fn sum -> sum - div(sum * percent, 100) end
end

prices = [1000, 500]

IO.puts(Pricing.total(prices, fn sum -> sum end))
IO.puts(Pricing.total(prices, fn sum -> max(sum - 300, 0) end))
IO.puts(Pricing.total(prices, Pricing.rate(20)))
