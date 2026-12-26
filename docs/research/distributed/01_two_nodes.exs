# 別のノードのプロセスにも、同じ send で手紙が届く（20章）
Code.require_file("lib/cluster.exs", __DIR__)
Logger.configure(level: :none)

greeter =
  defmodule Greeter do
    def hello(to), do: send(to, {:hello, node()})
  end

Cluster.start("a")
{_peer, b} = Cluster.start_peer("b")
IO.inspect(Enum.map(Node.list(), &Cluster.short/1), label: "つながった相手")

# 相手のノードでプロセスを起動し、返事をもらう。
# 動かす関数は、相手のノードにも読み込まれている必要がある
Cluster.copy_module(greeter, b)
pid = Node.spawn(b, Greeter, :hello, [self()])

receive do
  {:hello, from} -> IO.puts("#{Cluster.short(from)}からの手紙が届いた")
end

IO.inspect(node(pid) == b, label: "pidから居場所がわかる")

# ノードが止まると、中のプロセスを見張っていた側に知らせが届く
sleeper = Node.spawn(b, :timer, :sleep, [:infinity])
ref = Process.monitor(sleeper)
Node.monitor(b, true)
:erpc.cast(b, :erlang, :halt, [])

receive do
  {:DOWN, ^ref, :process, _, reason} ->
    IO.inspect(reason, label: "プロセスの終了理由")
end

receive do
  {:nodedown, ^b} -> IO.puts("ノードの停止にも気づいた")
end
