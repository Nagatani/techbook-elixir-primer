# Registryはノードごと、:globalは全体で名前を探す（20章）
Code.require_file("lib/cluster.exs", __DIR__)
Logger.configure(level: :none)

counter =
  defmodule Counter do
    use GenServer

    def start(name), do: GenServer.start(__MODULE__, 0, name: name)
    def add(name), do: GenServer.call(name, :add)

    # 起動を頼んだプロセスが終わっても、残るようにする
    def start_registry do
      parent = self()

      spawn(fn ->
        {:ok, _} = Registry.start_link(keys: :unique, name: Names)
        send(parent, :started)
        Process.sleep(:infinity)
      end)

      receive do
        :started -> :ok
      end
    end

    @impl true
    def init(count), do: {:ok, count}

    @impl true
    def handle_call(:add, _from, count) do
      {:reply, count + 1, count + 1}
    end
  end

Cluster.start("a")
{_peer, b} = Cluster.start_peer("b")
Cluster.copy_module(counter, b)

on_b = fn fun, args -> :erpc.call(b, Counter, fun, args) end

# ノードごとの名簿。同じ名前で、別々のカウンターができる
:ok = Counter.start_registry()
:ok = on_b.(:start_registry, [])
local = {:via, Registry, {Names, "lunch"}}
{:ok, _} = Counter.start(local)
{:ok, _} = on_b.(:start, [local])

result = {Counter.add(local), on_b.(:add, [local])}
IO.inspect(result, label: "Registry（aで1票、bで1票）")

# 全体の名簿。2つ目は起動できず、同じカウンターに届く
global = {:global, "lunch"}
{:ok, _} = Counter.start(global)
{:error, {:already_started, _}} = on_b.(:start, [global])

result = {Counter.add(global), on_b.(:add, [global])}
IO.inspect(result, label: ":global（aで1票、bで1票）")
