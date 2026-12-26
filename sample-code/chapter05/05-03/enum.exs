votes = [{"花子", "寿司"}, {"太郎", "カレー"}, {"次郎", "寿司"}]
options = Enum.map(votes, fn {_voter, option} -> option end)

IO.inspect(options, label: "map")
IO.inspect(Enum.filter(options, &(&1 == "寿司")), label: "filter")
IO.inspect(Enum.find(votes, &(elem(&1, 0) == "太郎")), label: "find")
IO.inspect(Enum.any?(options, &(&1 == "ピザ")), label: "any?")
IO.inspect(Enum.frequencies(options), label: "frequencies")

by_option = Enum.group_by(votes, &elem(&1, 1), &elem(&1, 0))
IO.inspect(by_option, label: "group_by")

IO.puts("番号を付ける")

for {option, n} <- Enum.with_index(["カレー", "寿司"], 1) do
  IO.puts("  #{n}. #{option}")
end
