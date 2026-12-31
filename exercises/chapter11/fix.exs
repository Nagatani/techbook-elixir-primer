# 課題2: 落ちたあとも使えるように、1か所だけ直す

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

{:ok, _pid} = Counter.start_link(nil)
Process.flag(:trap_exit, true)

IO.puts("はじめ: #{Counter.add(5)}")
Counter.crash()
Process.sleep(50)
IO.puts("落ちたあと: #{Counter.add(1)}")
