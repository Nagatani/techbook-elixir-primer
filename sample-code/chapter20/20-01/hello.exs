Code.require_file("../cluster.exs", __DIR__)
Logger.configure(level: :none)

greeter =
  defmodule Greeter do
    def hello(to), do: send(to, {:hello, node()})
  end

Cluster.start("a")
{_peer, b} = Cluster.start_peer("b")

# 動かす関数は、相手のノードにも読み込まれている必要がある
Cluster.copy_module(greeter, b)
pid = Node.spawn(b, Greeter, :hello, [self()])

receive do
  {:hello, from} -> IO.puts("#{Cluster.short(from)}から届いた")
end

IO.inspect(node(pid) == b, label: "pidから居場所がわかる")

# 相手のノードのプロセスも、同じように見張れる
sleeper = Node.spawn(b, :timer, :sleep, [:infinity])
ref = Process.monitor(sleeper)
:erpc.cast(b, :erlang, :halt, [])

receive do
  {:DOWN, ^ref, :process, _, reason} ->
    IO.inspect(reason, label: "ノードごと止まった")
end
