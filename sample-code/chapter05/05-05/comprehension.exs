# 2つのリストの組み合わせから、条件に合うものだけを残す
pairs =
  for day <- ["土", "日"],
      time <- [11, 12, 13],
      time != 12,
      do: {day, time}

IO.inspect(pairs)

# into: で、マップとして受け取る
lengths =
  for option <- ["カレー", "寿司"],
      into: %{},
      do: {option, String.length(option)}

IO.inspect(lengths)

# パターンに合わない要素は、読み飛ばされる
results = [{:ok, 3}, {:error, :closed}, {:ok, 5}]
IO.inspect(for {:ok, votes} <- results, do: votes)
