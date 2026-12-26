Logger.configure(level: :none)
parent = self()

# 票の数が負になるという、ありえない状態を見つけたら止まる
{pid, ref} =
  spawn_monitor(fn ->
    votes = -1
    true = votes >= 0
    send(parent, :saved)
  end)

receive do
  {:DOWN, ^ref, :process, ^pid, {reason, _stack}} ->
    IO.inspect(reason, label: "止まった理由")
end

receive do
  :saved -> IO.puts("おかしな値が保存された")
after
  0 -> IO.puts("おかしな値は保存されていない")
end

IO.puts("このプロセスは動き続けている")
