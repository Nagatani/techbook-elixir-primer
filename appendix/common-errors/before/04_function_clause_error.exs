defmodule Order do
  def total(price, count) when is_integer(price) do
    price * count
  end
end

# フォームから届いた値
params = %{"price" => "1200"}
IO.puts(Order.total(params["price"], 2))
