# 課題1: 実行する前に、4つの結果を紙に書く

votes = [12, 30, 7]

IO.inspect(Enum.reduce(votes, 0, fn n, acc -> max(n, acc) end),
  label: "ア"
)

IO.inspect(Enum.reduce(votes, [], fn n, acc -> [n | acc] end),
  label: "イ"
)

IO.inspect(for(n <- votes, n > 10, do: n * 10), label: "ウ")
IO.inspect(Enum.frequencies(["寿司", "カレー", "寿司"]), label: "エ")
