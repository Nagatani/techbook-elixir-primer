# 接続できても、:globalの名簿はすぐにはそろわない（20章）
Code.require_file("lib/cluster.exs", __DIR__)
Logger.configure(level: :none)

Cluster.start("a")
{_peer, b} = Cluster.start_peer("b")

# 一度切ってからつなぎ直し、aで登録した名前がbから見える時間を測る
:yes = :global.register_name(:leader, self())
Node.disconnect(b)
Process.sleep(200)
true = Node.connect(b)
IO.puts("接続できた: #{b in Node.list()}")

first = :erpc.call(b, :global, :whereis_name, [:leader])
IO.puts("直後にbから見えるか: #{first != :undefined}")

{time, :ok} = :timer.tc(fn -> Cluster.wait_for_global(b) end)
seen = :erpc.call(b, :global, :whereis_name, [:leader])
IO.puts("そろうまでの時間: #{div(time, 1000)}ミリ秒")
IO.puts("そのあとbから見えるか: #{seen != :undefined}")
