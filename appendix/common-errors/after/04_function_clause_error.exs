defmodule Order do
  def total(price, count) when is_integer(price) do
    price * count
  end
end

# フォームから届いた値
params = %{"price" => "1200"}
price = String.to_integer(params["price"])
IO.puts(Order.total(price, 2))
