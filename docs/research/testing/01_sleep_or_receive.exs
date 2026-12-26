# 時間を決めて待つテストは、なぜ不安定になるのか（14章）
#
# 数ミリ秒かかる仕事を500回頼み、「5ミリ秒待てば終わる」と
# 決めつける方法と、知らせが届くのを待つ方法を比べる。
work = fn parent ->
  spawn(fn ->
    # 仕事にかかる時間は、毎回少しずつ違う
    Process.sleep(Enum.random(1..6))
    send(parent, :done)
  end)
end

sleep_and_check = fn ->
  work.(self())
  Process.sleep(5)

  receive do
    :done -> :pass
  after
    0 -> :fail
  end
end

wait_for_message = fn ->
  work.(self())

  receive do
    :done -> :pass
  after
    1000 -> :fail
  end
end

# 1回ずつ別のプロセスで行い、残った手紙が次に混ざらないようにする
measure = fn trial ->
  {time, results} =
    :timer.tc(fn ->
      for _ <- 1..500, do: Task.await(Task.async(trial))
    end)

  failed = Enum.count(results, &(&1 == :fail))
  "500回のうち失敗 #{failed}回、#{div(time, 1000)}ミリ秒"
end

IO.puts("5ミリ秒待つ:     #{measure.(sleep_and_check)}")
IO.puts("知らせを待つ:    #{measure.(wait_for_message)}")
