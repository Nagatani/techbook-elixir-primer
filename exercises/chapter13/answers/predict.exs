# 課題1: 実行する前に、3つの結果を紙に書く

work = fn ms ->
  Process.sleep(ms)
  ms
end

started = System.monotonic_time(:millisecond)

results =
  [100, 300, 200]
  |> Enum.map(fn ms -> Task.async(fn -> work.(ms) end) end)
  |> Task.await_many()

elapsed = System.monotonic_time(:millisecond) - started

IO.inspect(results, label: "ア")
IO.inspect(elapsed >= 600, label: "イ 600ミリ秒以上かかったか")

:ets.new(:prices, [:named_table])
:ets.insert(:prices, {"寿司", 1200})
:ets.insert(:prices, {"寿司", 1500})
IO.inspect(:ets.lookup(:prices, "寿司"), label: "ウ")
