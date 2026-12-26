work = fn parent ->
  spawn(fn ->
    # かかる時間は、毎回少しずつ違う（1〜6ミリ秒）
    Process.sleep(Enum.random(1..6))
    send(parent, :done)
  end)
end

# 待つ時間を決めておき、そのあとで届いているかを見る
fixed = fn ->
  work.(self())
  Process.sleep(5)

  receive do
    :done -> :pass
  after
    0 -> :fail
  end
end

# 届くまで待つ。届かないときのために、上限だけを決める
until_done = fn ->
  work.(self())

  receive do
    :done -> :pass
  after
    1000 -> :fail
  end
end

# 1回ずつ別のプロセスで行い、残ったメッセージを混ぜない
trials = [{"5ミリ秒待つ", fixed}, {"届くまで待つ", until_done}]

for {label, trial} <- trials do
  results = for _ <- 1..300, do: Task.await(Task.async(trial))
  failed = Enum.count(results, &(&1 == :fail))
  IO.puts("#{label}: 300回のうち失敗#{failed}回（毎回変わる）")
end
