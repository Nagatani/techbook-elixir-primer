defmodule Busy do
  # 何も待たずに、計算だけを続ける
  def loop(n), do: loop(n + 1)
end

cores = System.schedulers_online()
busy = for _ <- 1..(cores * 2), do: spawn(fn -> Busy.loop(0) end)
Process.sleep(100)

parent = self()

{time, :pong} =
  :timer.tc(fn ->
    spawn(fn -> send(parent, :pong) end)

    receive do
      :pong -> :pong
    end
  end)

IO.puts("計算を続けるプロセス: #{length(busy)}個")
IO.puts("軽い仕事の応答: #{time}マイクロ秒")
Enum.each(busy, &Process.exit(&1, :kill))
