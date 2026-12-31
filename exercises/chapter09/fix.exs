# 課題2: 間違いが2つある。直して、見本と同じ出力にする

defmodule Doubler do
  def start, do: spawn(fn -> loop() end)

  defp loop do
    receive do
      {:double, from, n} -> send(from, {:answer, n * 2})
    end
  end
end

pid = Doubler.start()

ask = fn n ->
  # 別のプロセスから頼み、返事は自分で受け取るつもり
  spawn(fn -> send(pid, {:double, self(), n}) end)

  receive do
    {:answer, value} -> IO.puts("#{n}の2倍は#{value}")
  after
    200 -> IO.puts("#{n}の返事が来ない")
  end
end

ask.(3)
ask.(5)
