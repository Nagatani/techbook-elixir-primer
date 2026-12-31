# 課題2: 間違いが2つある。直して、見本と同じ出力にする

defmodule Menu do
  def prices, do: %{"寿司" => "1200", "カレー" => "時価"}

  # 値段を {:ok, 数} か {:error, 理由} で返すつもり
  def price(name) do
    with {:ok, text} <- Map.fetch(prices(), name),
         {price, ""} <- Integer.parse(text) do
      {:ok, price}
    end
  end
end

for name <- ["寿司", "カレー", "ピザ"] do
  IO.inspect(Menu.price(name))
end

message = if Menu.price("ピザ"), do: "注文できる", else: "注文できない"
IO.puts(message)
