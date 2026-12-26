defmodule Drill.Supervision do
  use Drill, title: "リンクとスーパーバイザー", chapter: 11

  drill "リンクは終了を伝える",
        "trap_exit を有効にすると、終了の知らせが手紙に変わる。" do
    Process.flag(:trap_exit, true)
    pid = spawn_link(fn -> exit(:boom) end)
    assert_receive {:EXIT, ^pid, reason}
    assert reason == __(:boom)
  end

  drill "リンクした相手も落ちる",
        "trap_exit がなければ、片方の異常終了で両方が終わる。" do
    {pid, ref} =
      spawn_monitor(fn ->
        spawn_link(fn -> exit(:boom) end)
        Process.sleep(:infinity)
      end)

    assert_receive {:DOWN, ^ref, :process, ^pid, reason}
    assert reason == __(:boom)
  end

  drill "正常な終了は巻き込まない", ":normal での終了では、相手は落ちない。" do
    parent = self()

    spawn(fn ->
      spawn_link(fn -> :ok end)
      Process.sleep(30)
      send(parent, :still_alive)
    end)

    assert_receive message
    assert message == __(:still_alive)
  end

  drill "モニターは一方通行", "監視する側は、相手が落ちても手紙を受け取るだけ。" do
    {pid, ref} = spawn_monitor(fn -> exit(:boom) end)
    assert_receive {:DOWN, ^ref, :process, ^pid, :boom}
    assert Process.alive?(self()) == __(true)
  end

  drill "いない相手のモニター", "すぐに :noproc の知らせが届く。" do
    pid = spawn(fn -> :ok end)
    Process.sleep(20)
    ref = Process.monitor(pid)
    assert_receive {:DOWN, ^ref, _, _, reason}
    assert reason == __(:noproc)
  end

  defmodule Counter do
    use Agent, restart: :permanent

    def start_link(name) do
      Agent.start_link(fn -> 0 end, name: name)
    end

    def up(name), do: Agent.update(name, &(&1 + 1))
    def value(name), do: Agent.get(name, & &1)

    # 落として、別のpidで動き始めるまで待つ
    def crash(name) do
      old = Process.whereis(name)
      Process.exit(old, :kill)
      wait(name, old)
    end

    defp wait(name, old) do
      case Process.whereis(name) do
        pid when is_pid(pid) and pid != old ->
          pid

        _ ->
          Process.sleep(5)
          wait(name, old)
      end
    end
  end

  defp start(names, strategy) do
    children =
      for n <- names, do: Supervisor.child_spec({Counter, n}, id: n)

    Supervisor.start_link(children, strategy: strategy)
  end

  drill "再起動すると初期状態", "名前は同じでも、別のプロセスになる。" do
    {:ok, _sup} = start([:a1], :one_for_one)
    old = Process.whereis(:a1)
    Counter.up(:a1)
    assert Counter.value(:a1) == __(1)
    new = Counter.crash(:a1)
    assert Counter.value(:a1) == __(0)
    assert new == old == __(false)
  end

  drill "one_for_one", "落ちたプロセスだけを再起動する。" do
    {:ok, _sup} = start([:b1, :b2], :one_for_one)
    Counter.up(:b1)
    Counter.up(:b2)
    Counter.crash(:b1)
    assert Counter.value(:b1) == __(0)
    assert Counter.value(:b2) == __(1)
  end

  drill "one_for_all", "1つ落ちたら、全部を再起動する。" do
    {:ok, sup} = start([:c1, :c2], :one_for_all)
    Counter.up(:c2)
    Counter.crash(:c1)
    # 全部の再起動が終わってから答える
    Supervisor.which_children(sup)
    assert Counter.value(:c2) == __(0)
  end

  drill "rest_for_one", "落ちたものと、それより後に起動したものを再起動する。" do
    {:ok, sup} = start([:d1, :d2, :d3], :rest_for_one)
    Enum.each([:d1, :d2, :d3], &Counter.up/1)
    Counter.crash(:d2)
    Supervisor.which_children(sup)
    values = Enum.map([:d1, :d2, :d3], &Counter.value/1)
    assert values == __([1, 0, 0])
  end

  drill "子の数", "count_children で、動いている子の数がわかる。" do
    {:ok, sup} = start([:e1, :e2], :one_for_one)
    assert Supervisor.count_children(sup).active == __(2)
  end

  drill "再起動の種類",
        ":transient は異常終了のときだけ再起動する。:normal では戻らない。" do
    spec = %{
      id: :job,
      start: {Task, :start_link, [fn -> :ok end]},
      restart: :transient
    }

    {:ok, sup} = Supervisor.start_link([spec], strategy: :one_for_one)
    Process.sleep(50)
    assert Supervisor.count_children(sup).active == __(0)
  end

  drill "あきらめるとき",
        "上限を超えて落ちると、スーパーバイザー自身も終了する。" do
    Process.flag(:trap_exit, true)

    bad = %{
      id: :bad,
      start: {Task, :start_link, [fn -> exit(:always) end]},
      restart: :permanent
    }

    {:ok, sup} =
      Supervisor.start_link([bad],
        strategy: :one_for_one,
        max_restarts: 3,
        max_seconds: 5
      )

    assert_receive {:EXIT, ^sup, reason}, 1000
    assert reason == __(:shutdown)
  end

  drill "動的に増やす", "DynamicSupervisor は、あとから子を足せる。" do
    {:ok, sup} = DynamicSupervisor.start_link(strategy: :one_for_one)
    {:ok, _} = DynamicSupervisor.start_child(sup, {Counter, :f1})
    {:ok, pid} = DynamicSupervisor.start_child(sup, {Counter, :f2})
    assert DynamicSupervisor.count_children(sup).active == __(2)
    DynamicSupervisor.terminate_child(sup, pid)
    assert DynamicSupervisor.count_children(sup).active == __(1)
  end

  drill "Registry で名前を付ける",
        "文字列などを名前にできる。アトムを増やさずに済む。" do
    {:ok, _} = Registry.start_link(keys: :unique, name: Drill.Reg)
    name = {:via, Registry, {Drill.Reg, "poll:42"}}
    {:ok, pid} = Agent.start_link(fn -> "昼食" end, name: name)
    assert Agent.get(name, & &1) == __("昼食")
    assert Registry.lookup(Drill.Reg, "poll:42") == __([{pid, nil}])
    assert Registry.lookup(Drill.Reg, "poll:99") == __([])
  end

  drill "戦略を選ぶ", "何が一緒に壊れるかで選ぶ。" do
    choose = fn
      "投票ごとのプロセス。互いに無関係" -> __(:one_for_one)
      "接続と、その接続を使う後続の処理" -> __(:rest_for_one)
    end

    assert choose.("投票ごとのプロセス。互いに無関係") == :one_for_one
    assert choose.("接続と、その接続を使う後続の処理") == :rest_for_one
  end
end
