defmodule Menu do
  def prices, do: %{"寿司" => "1200", "カレー" => "時価"}

  def price(name) do
    with {:ok, text} <- find(name), do: to_price(text)
  end

  # 失敗の形を、{:error, 理由} にそろえる
  defp find(name) do
    case Map.fetch(prices(), name) do
      {:ok, text} -> {:ok, text}
      :error -> {:error, :not_found}
    end
  end

  defp to_price(text) do
    case Integer.parse(text) do
      {price, ""} -> {:ok, price}
      _ -> {:error, :not_a_number}
    end
  end
end

for name <- ["寿司", "カレー", "ピザ"] do
  IO.inspect(Menu.price(name))
end

# {:error, 理由} も真なので、形で分ける
message =
  case Menu.price("ピザ") do
    {:ok, _price} -> "注文できる"
    {:error, _reason} -> "注文できない"
  end

IO.puts(message)
