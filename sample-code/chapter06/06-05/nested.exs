poll = %{title: "昼食", counts: %{"寿司" => 2}, owner: %{name: "花子"}}

# 1段ずつ更新する
counts = Map.update(poll.counts, "寿司", 1, &(&1 + 1))
IO.inspect(%{poll | counts: counts}.counts)

# キーがなければ、3つ目の引数の値から始まる
IO.inspect(Map.update(poll.counts, "カレー", 1, &(&1 + 1)))

# 道順を書いて、奥の値だけを変える
renamed = update_in(poll.owner.name, &(&1 <> "さん"))
IO.puts(renamed.owner.name)
