defmodule Pong do
  def loop do
    receive do
      {:ping, from, n} ->
        send(from, {:pong, n})
        loop()
    end
  end
end

defmodule Ping do
  # 残りの回数が0になったら終わる
  def play(_pid, 0), do: IO.puts("終わり")

  def play(pid, left) do
    send(pid, {:ping, self(), left})

    receive do
      {:pong, ^left} -> IO.puts("残り#{left - 1}回")
    end

    play(pid, left - 1)
  end
end

pid = spawn(&Pong.loop/0)
Ping.play(pid, 10)
