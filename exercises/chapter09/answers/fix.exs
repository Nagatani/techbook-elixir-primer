defmodule Doubler do
  def start, do: spawn(fn -> loop() end)

  defp loop do
    receive do
      {:double, from, n} ->
        send(from, {:answer, n * 2})
        # 次の依頼を待つために、自分を呼び直す
        loop()
    end
  end
end

pid = Doubler.start()

ask = fn n ->
  # 返事の宛先は、spawn の外で取り出しておく
  parent = self()
  spawn(fn -> send(pid, {:double, parent, n}) end)

  receive do
    {:answer, value} -> IO.puts("#{n}の2倍は#{value}")
  after
    200 -> IO.puts("#{n}の返事が来ない")
  end
end

ask.(3)
ask.(5)
