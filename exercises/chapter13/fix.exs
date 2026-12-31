# 課題2: Task を使っているのに、速くならない。1か所だけ直す

slow_double = fn n ->
  Process.sleep(100)
  n * 2
end

{time, results} =
  :timer.tc(fn ->
    Enum.map(1..5, fn n ->
      task = Task.async(fn -> slow_double.(n) end)
      Task.await(task)
    end)
  end)

IO.inspect(results)
IO.puts(if time < 300_000, do: "同時に進んだ", else: "1つずつ進んだ")
