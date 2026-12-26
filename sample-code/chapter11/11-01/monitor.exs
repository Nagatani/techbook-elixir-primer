Logger.configure(level: :none)

# 見張るだけ。終わったことが、メッセージで届く
pid = spawn(fn -> raise "計算に失敗" end)
ref = Process.monitor(pid)

receive do
  {:DOWN, ^ref, :process, ^pid, {error, _stack}} ->
    IO.puts("モニター: #{Exception.message(error)}")
end

# リンクした相手が異常終了すると、自分も終わる
parent =
  spawn(fn ->
    spawn_link(fn -> raise "計算に失敗" end)
    Process.sleep(:infinity)
  end)

ref = Process.monitor(parent)

receive do
  {:DOWN, ^ref, :process, ^parent, _reason} ->
    IO.puts("リンク: 眠っていただけの親も、一緒に終わった")
end

# すでにいない相手を見張っても、すぐに知らせが来る
ref = Process.monitor(pid)

receive do
  {:DOWN, ^ref, :process, ^pid, reason} ->
    IO.puts("もういない相手: #{inspect(reason)}")
end
