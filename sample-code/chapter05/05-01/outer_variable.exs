votes = [12, 30, 7]
total = 0

# 中の total は、外側の total とは別の名前になる
Enum.each(votes, fn n -> total = total + n end)
IO.puts("Enum.each のあと: #{total}")

total = Enum.reduce(votes, 0, fn n, acc -> acc + n end)
IO.puts("Enum.reduce の結果: #{total}")
