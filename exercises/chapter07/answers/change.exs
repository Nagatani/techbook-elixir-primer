defmodule Order do
  def prices, do: %{"寿司" => 1200, "カレー" => 800}

  def total(name, count) do
    with {:ok, price} <- find(name),
         :ok <- check_count(count),
         :ok <- check_budget(price * count) do
      {:ok, price * count}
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

  defp check_budget(total) when total <= 1000, do: :ok
  defp check_budget(_total), do: {:error, :over_budget}
end

IO.inspect(Order.total("カレー", 1))
IO.inspect(Order.total("ピザ", 1))
IO.inspect(Order.total("カレー", 0))
IO.inspect(Order.total("寿司", 1))
