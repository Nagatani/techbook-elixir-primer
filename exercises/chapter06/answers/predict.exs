# 課題1: 実行する前に、4つの結果を紙に書く

poll = %{title: "昼食", limit: 10}

IO.inspect(poll[:owner], label: "ア")
IO.inspect(Map.get(poll, :owner, "未定"), label: "イ")

updated = %{poll | limit: 20}
IO.inspect({poll.limit, updated.limit}, label: "ウ")

counts = %{"寿司" => 2}
counts = Map.update(counts, "カレー", 1, &(&1 + 1))
IO.inspect(counts["カレー"], label: "エ")
