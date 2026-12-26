Code.require_file("../cluster.exs", __DIR__)
Logger.configure(level: :none)

counter =
  defmodule Counter do
    use GenServer

    def start(name), do: GenServer.start(__MODULE__, 0, name: name)
    def add(name), do: GenServer.call(name, :add)

    # 台帳を起動し、頼んだ側が終わっても残るようにする
    def start_registry do
      opts = [keys: :unique, name: Names]
      {:ok, pid} = Registry.start_link(opts)
      Process.unlink(pid)
      :ok
    end

    @impl true
    def init(count), do: {:ok, count}

    @impl true
    def handle_call(:add, _from, n), do: {:reply, n + 1, n + 1}
  end

Cluster.start("a")
{_peer, b} = Cluster.start_peer("b")
Cluster.copy_module(counter, b)
on_b = fn fun, args -> :erpc.call(b, Counter, fun, args) end

# Registryは、ノードごとの台帳
:ok = Counter.start_registry()
:ok = on_b.(:start_registry, [])
local = {:via, Registry, {Names, "lunch"}}
{:ok, _} = Counter.start(local)
{:ok, _} = on_b.(:start, [local])
votes = {Counter.add(local), on_b.(:add, [local])}
IO.inspect(votes, label: "Registry（aで1票、bで1票）")

# :global は、つながったノード全体の台帳
global = {:global, "lunch"}
{:ok, _} = Counter.start(global)
{:error, {:already_started, _}} = on_b.(:start, [global])
votes = {Counter.add(global), on_b.(:add, [global])}
IO.inspect(votes, label: ":global（aで1票、bで1票）")
