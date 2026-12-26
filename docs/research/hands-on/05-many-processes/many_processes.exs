count = 100_000
parent = self()

{time, sum} =
  :timer.tc(fn ->
    for n <- 1..count, do: spawn(fn -> send(parent, n * 2) end)

    Enum.reduce(1..count, 0, fn _, sum ->
      receive do
        value -> sum + value
      end
    end)
  end)

IO.puts("合計: #{sum}")
IO.puts("時間: #{div(time, 1000)}ミリ秒")

pid = spawn(fn -> Process.sleep(:infinity) end)
{:memory, bytes} = Process.info(pid, :memory)
IO.puts("起動直後のプロセス1個のメモリ: #{bytes}バイト")
