defmodule Counter do
  def start(count), do: spawn(fn -> loop(count) end)

  def add(pid, n), do: send(pid, {:add, n})

  def value(pid) do
    ref = make_ref()
    send(pid, {:value, self(), ref})

    receive do
      {^ref, count} -> {:ok, count}
    after
      1000 -> {:error, :timeout}
    end
  end

  defp loop(count) do
    receive do
      {:add, n} ->
        loop(count + n)

      {:value, from, ref} ->
        send(from, {ref, count})
        loop(count)
    end
  end
end

pid = Counter.start(0)
Counter.add(pid, 1)
Counter.add(pid, 2)
IO.inspect(Counter.value(pid), label: "合計")
