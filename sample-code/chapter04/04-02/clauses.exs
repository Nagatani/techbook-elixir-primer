defmodule Discount do
  # 引数の形とガードで、選ばれる節が決まる
  def price(amount, {:rate, percent}) when percent in 0..100 do
    amount - div(amount * percent, 100)
  end

  def price(amount, {:off, yen}) when yen >= amount, do: 0
  def price(amount, {:off, yen}), do: amount - yen
  def price(amount, :none), do: amount
end

IO.puts(Discount.price(1000, {:rate, 20}))
IO.puts(Discount.price(1000, {:off, 300}))
IO.puts(Discount.price(1000, {:off, 5000}))
IO.puts(Discount.price(1000, :none))
