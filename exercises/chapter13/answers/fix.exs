slow_double = fn n ->
  Process.sleep(100)
  n * 2
end

{time, results} =
  :timer.tc(fn ->
    # 先に全部を始めてから、まとめて待つ
    1..5
    |> Enum.map(fn n -> Task.async(fn -> slow_double.(n) end) end)
    |> Task.await_many()
  end)

IO.inspect(results)
IO.puts(if time < 300_000, do: "同時に進んだ", else: "1つずつ進んだ")
