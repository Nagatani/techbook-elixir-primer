defmodule Busy do
  # I/Oを待たず計算し続ける
  def run(until) do
    if System.monotonic_time(:millisecond) < until, do: run(until)
  end
end

cores = System.schedulers_online()
until = System.monotonic_time(:millisecond) + 2000
for _ <- 1..cores, do: spawn(fn -> Busy.run(until) end)
Process.sleep(100)

{time, :done} =
  :timer.tc(fn -> Task.await(Task.async(fn -> :done end)) end)

IO.puts("軽い仕事が終わるまで: #{Float.round(time / 1000, 1)}ミリ秒")
