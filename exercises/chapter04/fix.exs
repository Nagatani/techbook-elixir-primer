# 課題2: 間違いが2つある。直して、見本と同じ出力にする

defmodule Badge do
  def show(votes) when votes >= 0, do: "参加中"
  def show(votes) when votes >= 100, do: "人気"
end

"120, 30 ,8"
|> Enum.map(&String.trim/1)
|> String.split(",")
|> Enum.map(&String.to_integer/1)
|> Enum.map(&Badge.show/1)
|> IO.inspect()
