# 接続が切れると、:globalの名前も二重になる（20章）
Code.require_file("lib/cluster.exs", __DIR__)
Logger.configure(level: :none)

holder =
  defmodule Holder do
    # 名前を登録して、終わるまで待ち続けるプロセス
    def start(name) do
      pid = spawn(fn -> Process.sleep(:infinity) end)
      {:global.register_name(name, pid), pid}
    end
  end

Cluster.start("a")
{peer, b} = Cluster.start_peer("b")
Cluster.copy_module(holder, b)

# 相手とのやり取りは、ノード間の接続とは別の経路で行う
on_b = fn m, f, a -> :peer.call(peer, m, f, a) end

wait = fn wait, check ->
  unless check.() do
    Process.sleep(20)
    wait.(wait, check)
  end
end

{:yes, on_a} = Holder.start(:leader)

IO.inspect(on_b.(Holder, :start, [:leader]) |> elem(0),
  label: "接続中にbで登録"
)

# 接続を切ると、bから見て、名前の持ち主がいなくなる
Node.disconnect(b)

wait.(wait, fn ->
  on_b.(:global, :whereis_name, [:leader]) == :undefined
end)

{:yes, pid_b} = on_b.(Holder, :start, [:leader])
IO.puts("切断中: aにもbにも :leader がいる")

# つなぎ直すと、重複が見つかり、片方が強制終了される
true = Node.connect(b)
:global.sync()

wait.(wait, fn ->
  not Process.alive?(on_a) or not on_b.(Process, :alive?, [pid_b])
end)

survivors =
  Enum.count(
    [Process.alive?(on_a), on_b.(Process, :alive?, [pid_b])],
    & &1
  )

IO.puts("再接続後: 生き残ったのは#{survivors}つだけ")
