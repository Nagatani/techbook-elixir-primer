# 課題1: 実行する前に、README.md の表を埋める

defmodule Entry do
  def parse(text) do
    with {:ok, n} <- to_integer(text),
         :ok <- check(n) do
      {:ok, n * 10}
    end
  end

  defp to_integer(text) do
    case Integer.parse(text) do
      {n, ""} -> {:ok, n}
      _ -> {:error, :not_a_number}
    end
  end

  defp check(n) when n > 0, do: :ok
  defp check(_n), do: {:error, :too_small}
end

for text <- ["3", "三", "0", "3票"] do
  IO.puts("#{text} → #{inspect(Entry.parse(text))}")
end
