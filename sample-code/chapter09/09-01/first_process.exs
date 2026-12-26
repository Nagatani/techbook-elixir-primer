IO.inspect(self(), label: "自分")

pid = spawn(fn -> IO.inspect(self(), label: "新しいプロセス") end)

Process.sleep(50)
IO.inspect(Process.alive?(pid), label: "まだ生きているか")

waiting = spawn(fn -> Process.sleep(:infinity) end)
{:memory, bytes} = Process.info(waiting, :memory)
IO.puts("プロセス1個のメモリ: #{bytes}バイト")
