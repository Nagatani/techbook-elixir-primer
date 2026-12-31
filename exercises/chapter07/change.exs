# 課題3: 入れ子の case を、with で書き直す。
# 終わったら、1000円を超える注文を {:error, :over_budget} で断る

defmodule Order do
  def prices, do: %{"寿司" => 1200, "カレー" => 800}

  def total(name, count) do
    case find(name) do
      {:ok, price} ->
        case check_count(count) do
          :ok -> {:ok, price * count}
          {:error, reason} -> {:error, reason}
        end

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp find(name) do
    case Map.fetch(prices(), name) do
      {:ok, price} -> {:ok, price}
      :error -> {:error, :not_found}
    end
  end

  defp check_count(count) when count > 0, do: :ok
  defp check_count(_count), do: {:error, :bad_count}
end

IO.inspect(Order.total("カレー", 1))
IO.inspect(Order.total("ピザ", 1))
IO.inspect(Order.total("カレー", 0))
IO.inspect(Order.total("寿司", 1))
