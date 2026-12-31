# 課題3: bが止まった知らせと、またつながった知らせを受け取る

Code.require_file(
  "../../sample-code/chapter20/cluster.exs",
  __DIR__
)

Logger.configure(level: :none)

Cluster.start("a")
{_peer, b} = Cluster.start_peer("b")

IO.puts("つながっているノードの数: #{length(Node.list())}")
:erpc.cast(b, :erlang, :halt, [])
Process.sleep(500)
IO.puts("止めたあと: #{length(Node.list())}")
