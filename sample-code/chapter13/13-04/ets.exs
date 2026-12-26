# 表を作る。名前が付くので、どのプロセスからも読める
:ets.new(:results, [:set, :named_table, :protected])

:ets.insert(:results, {"昼食", [{"寿司", 3}, {"カレー", 1}]})
:ets.insert(:results, {"旅行", [{"山", 2}, {"海", 2}]})

IO.inspect(:ets.lookup(:results, "昼食"), label: "読む")
IO.inspect(:ets.lookup(:results, "夕食"), label: "無いキー")

# 別のプロセスからも、メッセージを使わずに読める
read = Task.async(fn -> length(:ets.lookup(:results, "旅行")) end)
IO.inspect(Task.await(read), label: "別のプロセスから読めた行")

# 持ち主が終わると、表も消える
owner =
  spawn(fn ->
    :ets.new(:short_life, [:named_table])
    Process.sleep(:infinity)
  end)

Process.sleep(20)
IO.inspect(:ets.whereis(:short_life) != :undefined, label: "持ち主がいる")
Process.exit(owner, :kill)
Process.sleep(20)
IO.inspect(:ets.whereis(:short_life) != :undefined, label: "いなくなった")
