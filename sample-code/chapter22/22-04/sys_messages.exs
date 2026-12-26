defmodule Counter do
  use GenServer

  def add(pid, n), do: GenServer.call(pid, {:add, n})

  @impl true
  def init(count), do: {:ok, count}

  @impl true
  def handle_call({:add, n}, _from, count), do: {:reply, :ok, count + n}
end

{:ok, pid} = GenServer.start_link(Counter, 0)

# これから受け取る依頼を数えるように頼む
:ok = :sys.statistics(pid, true)
for n <- 1..3, do: Counter.add(pid, n)

{:ok, stats} = :sys.statistics(pid, :get)
IO.inspect(stats[:messages_in], label: "受け取った数")
IO.inspect(:sys.get_state(pid), label: "いまの状態")
IO.inspect(:proc_lib.initial_call(pid), label: "起動した関数")

# receiveだけで作ったプロセスは、共通の問い合わせに答えられない
handmade = spawn(fn -> receive(do: (:stop -> :ok)) end)

try do
  :sys.get_state(handmade, 100)
catch
  :exit, {:timeout, _} -> IO.puts("手作りのプロセス: 返事がない")
end
