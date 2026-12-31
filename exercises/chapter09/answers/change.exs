defmodule Total do
  def start, do: spawn(fn -> loop(0) end)
  def add(pid, n), do: send(pid, {:add, n})

  def value(pid), do: ask(pid, :value)
  def reset(pid), do: ask(pid, :reset)

  # 返事を待つ部分は、どちらの依頼でも同じ
  defp ask(pid, request) do
    ref = make_ref()
    send(pid, {request, self(), ref})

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

      {:reset, from, ref} ->
        send(from, {ref, total})
        loop(0)
    end
  end
end

pid = Total.start()
Total.add(pid, 10)
Total.add(pid, 5)
IO.inspect(Total.value(pid), label: "合計")
IO.inspect(Total.reset(pid), label: "戻す前")
IO.inspect(Total.value(pid), label: "戻したあと")
