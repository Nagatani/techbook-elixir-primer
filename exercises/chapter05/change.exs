# 課題3: reduce で書いた処理を、目的に合う Enum の関数で書き直す。
# 終わったら、票の多い順に並べる

votes = [{"寿司", 12}, {"カレー", 30}, {"ラーメン", 0}]

names =
  votes
  |> Enum.reduce([], fn {option, n}, acc ->
    if n > 0, do: [option | acc], else: acc
  end)
  |> Enum.reverse()

IO.inspect(names)
