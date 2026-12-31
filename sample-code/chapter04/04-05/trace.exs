"  寿司, カレー ,寿司,, ラーメン "
|> String.split(",")
|> IO.inspect(label: "1. 区切る")
|> Enum.map(&String.trim/1)
|> IO.inspect(label: "2. 空白を除く")
|> Enum.reject(&(&1 == ""))
|> IO.inspect(label: "3. 空の項目を捨てる")
|> Enum.uniq()
|> IO.inspect(label: "4. 重複を捨てる")
