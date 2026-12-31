defmodule Price do
  defstruct [:amount]

  def new(amount), do: %Price{amount: amount}

  defimpl String.Chars do
    def to_string(price), do: "#{price.amount}円"
  end
end

price = Price.new(1200)
IO.puts("寿司は#{price}")
