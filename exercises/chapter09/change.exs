# 課題3: 合計を0に戻し、戻す前の合計を返す reset/1 を足す

defmodule Total do
  def start, do: spawn(fn -> loop(0) end)
  def add(pid, n), do: send(pid, {:add, n})

  def value(pid) do
    ref = make_ref()
    send(pid, {:value, self(), ref})

    receive do
      {^ref, total} -> total
    after
      500 -> :timeout
    end
  end

  defp loop(total) do
    receive do
      {:add, n} ->
        loop(total + n)

      {:value, from, ref} ->
        send(from, {ref, total})
        loop(total)
    end
  end
end

pid = Total.start()
Total.add(pid, 10)
Total.add(pid, 5)
IO.inspect(Total.value(pid), label: "合計")
# 書けたら、次の2行の先頭の # を消す
# IO.inspect(Total.reset(pid), label: "戻す前")
# IO.inspect(Total.value(pid), label: "戻したあと")
