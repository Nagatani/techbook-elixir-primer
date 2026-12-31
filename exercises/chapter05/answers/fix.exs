votes = [12, 30, 7]

# 結果は、戻り値で受け取る。件数だけなら length(votes) でもよい
count = Enum.reduce(votes, 0, fn _n, acc -> acc + 1 end)
IO.puts("件数: #{count}")

# 足さない回でも、それまでの合計を返す
total =
  Enum.reduce(votes, 0, fn n, acc ->
    if n >= 10, do: acc + n, else: acc
  end)

IO.puts("合計: #{inspect(total)}")
