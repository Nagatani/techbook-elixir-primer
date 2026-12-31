defmodule Age do
  def parse(text) do
    case Integer.parse(text) do
      {age, ""} when age in 0..120 -> {:ok, age}
      {_age, ""} -> {:error, :out_of_range}
      _ -> {:error, :not_a_number}
    end
  end

  # 失敗したら止める版
  def parse!(text) do
    case parse(text) do
      {:ok, age} -> age
      {:error, reason} -> raise ArgumentError, "年齢ではない: #{reason}"
    end
  end
end

for text <- ["20", "二十", "20歳", "999"] do
  IO.inspect(Age.parse(text))
end

IO.inspect(Age.parse!("20"))
