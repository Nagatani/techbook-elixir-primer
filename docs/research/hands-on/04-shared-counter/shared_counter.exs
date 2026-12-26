defmodule Counter do
  use GenServer

  def start_link, do: GenServer.start_link(__MODULE__, 0)
  def increment(pid), do: GenServer.call(pid, :increment)
  def get(pid), do: GenServer.call(pid, :get)
  def put(pid, value), do: GenServer.call(pid, {:put, value})

  @impl true
  def init(count), do: {:ok, count}

  @impl true
  def handle_call(:increment, _from, count),
    do: {:reply, :ok, count + 1}

  def handle_call(:get, _from, count), do: {:reply, count, count}
  def handle_call({:put, value}, _from, _count), do: {:reply, :ok, value}
end

run = fn work ->
  {:ok, pid} = Counter.start_link()

  1..1000
  |> Enum.map(fn _ ->
    Task.async(fn -> for _ <- 1..100, do: work.(pid) end)
  end)
  |> Task.await_many(60_000)

  Counter.get(pid)
end

IO.puts("期待する値: 100000")
IO.puts("incrementを依頼: #{run.(&Counter.increment/1)}")

# 読み取りと書き込みを別々に依頼すると、間に割り込まれる
racy = fn pid -> Counter.put(pid, Counter.get(pid) + 1) end
IO.puts("getとputに分割: #{run.(racy)}")
