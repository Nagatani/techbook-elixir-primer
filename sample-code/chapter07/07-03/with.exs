defmodule Entry do
  def parse(line) do
    with {:ok, name, text} <- split(line),
         {:ok, age} <- to_integer(text),
         :ok <- check_range(age) do
      {:ok, {name, age}}
    end
  end

  # 失敗の形を、{:error, 理由} にそろえる小さな関数
  defp split(line) do
    case String.split(line, ",") do
      [name, text] -> {:ok, name, text}
      _ -> {:error, :bad_format}
    end
  end

  defp to_integer(text) do
    case Integer.parse(text) do
      {number, ""} -> {:ok, number}
      _ -> {:error, :not_a_number}
    end
  end

  defp check_range(age) when age in 0..120, do: :ok
  defp check_range(_age), do: {:error, :out_of_range}
end

for line <- ["花子,20", "花子", "太郎,二十", "次郎,999"] do
  IO.inspect(Entry.parse(line))
end
