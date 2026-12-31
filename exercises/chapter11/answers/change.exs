Logger.configure(level: :none)

defmodule Counter do
  use GenServer

  def start_link(_),
    do: GenServer.start_link(__MODULE__, 0, name: __MODULE__)

  def add(n), do: GenServer.call(__MODULE__, {:add, n})
  def crash, do: GenServer.cast(__MODULE__, :crash)

  @impl true
  def init(count), do: {:ok, count}

  @impl true
  def handle_call({:add, n}, _from, count) do
    {:reply, count + n, count + n}
  end

  @impl true
  def handle_cast(:crash, _count), do: raise("わざと落とす")
end

Process.flag(:trap_exit, true)

{:ok, sup} =
  Supervisor.start_link([Counter],
    strategy: :one_for_one,
    max_restarts: 1
  )

for n <- 1..2 do
  Counter.crash()
  Process.sleep(50)
  IO.puts("#{n}回落としたあと: 監視役は#{Process.alive?(sup)}")
end

receive do
  {:EXIT, ^sup, reason} -> IO.puts("監視役が終わった: #{inspect(reason)}")
end
