Code.require_file(
  "../../../sample-code/chapter20/cluster.exs",
  __DIR__
)

Logger.configure(level: :none)

Cluster.start("a")
# ノードの増減を、メッセージで知らせてもらう
:ok = :net_kernel.monitor_nodes(true)
{_peer, b} = Cluster.start_peer("b")

receive do
  {:nodeup, ^b} -> IO.puts("#{Cluster.short(b)}がつながった")
end

:erpc.cast(b, :erlang, :halt, [])

receive do
  {:nodedown, ^b} -> IO.puts("#{Cluster.short(b)}がいなくなった")
end
