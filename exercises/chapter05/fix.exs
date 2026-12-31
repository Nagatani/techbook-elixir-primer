# 課題2: 間違いが2つある。直して、見本と同じ出力にする

votes = [12, 30, 7]

count = 0
Enum.each(votes, fn _n -> count = count + 1 end)
IO.puts("件数: #{count}")

# 10票以上のものだけを足す
total = Enum.reduce(votes, 0, fn n, acc -> if n >= 10, do: acc + n end)
IO.puts("合計: #{inspect(total)}")
