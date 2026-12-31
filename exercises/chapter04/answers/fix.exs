defmodule Badge do
  # 狭い条件を、先に書く
  def show(votes) when votes >= 100, do: "人気"
  def show(votes) when votes >= 0, do: "参加中"
end

# 区切ってリストにしてから、要素ごとに空白を除く
"120, 30 ,8"
|> String.split(",")
|> Enum.map(&String.trim/1)
|> Enum.map(&String.to_integer/1)
|> Enum.map(&Badge.show/1)
|> IO.inspect()
