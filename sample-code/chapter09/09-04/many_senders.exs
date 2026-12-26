defmodule Counter do
  def start(count), do: spawn(fn -> loop(count) end)

  defp loop(count) do
    receive do
      {:add, n} ->
        loop(count + n)

      {:value, from} ->
        send(from, {:count, count})
        loop(count)
    end
  end
end

counter = Counter.start(0)

# 1000個のプロセスが、それぞれ1000回ずつ頼む
1..1000
|> Enum.map(fn _ ->
  Task.async(fn -> for _ <- 1..1000, do: send(counter, {:add, 1}) end)
end)
|> Task.await_many()

send(counter, {:value, self()})

receive do
  {:count, count} -> IO.puts("合計: #{count}")
end
