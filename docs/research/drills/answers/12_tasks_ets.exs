defmodule Drill.TasksEts do
  use Drill, title: "Task・Agent・ETS", chapter: 13

  drill "頼んで、待つ", "async で始め、await で結果を受け取る。" do
    task = Task.async(fn -> 1 + 2 end)
    assert Task.await(task) == __(3)
  end

  drill "順番", "終わる順ではなく、頼んだ順に結果が並ぶ。" do
    results =
      [30, 10, 20]
      |> Enum.map(fn ms ->
        Task.async(fn ->
          Process.sleep(ms)
          ms
        end)
      end)
      |> Task.await_many()

    assert results == __([30, 10, 20])
  end

  drill "同時に待つ", "50ミリ秒の仕事を4つ同時に行うと、合計は200ミリ秒より短い。" do
    {micro, _} =
      :timer.tc(fn ->
        1..4
        |> Enum.map(fn _ -> Task.async(fn -> Process.sleep(50) end) end)
        |> Task.await_many()
      end)

    assert micro < 200_000 == __(true)
  end

  drill "数を制限する", "async_stream は、同時に動かす数を決められる。" do
    results =
      [1, 2, 3]
      |> Task.async_stream(&(&1 * 10), max_concurrency: 2)
      |> Enum.to_list()

    assert results == __(ok: 10, ok: 20, ok: 30)
  end

  drill "時間切れを値にする",
        "yield は nil を返す。もう要らないなら shutdown で止める。" do
    task = Task.async(fn -> Process.sleep(1000) end)
    assert Task.yield(task, 10) == __(nil)
    assert Task.shutdown(task) == __(nil)
    assert Process.alive?(task.pid) == __(false)
  end

  drill "失敗を値にする", "async_nolink なら、呼び出した側は巻き込まれない。" do
    {:ok, sup} = Task.Supervisor.start_link()
    task = Task.Supervisor.async_nolink(sup, fn -> exit(:boom) end)
    assert Task.yield(task, 1000) == __({:exit, :boom})
  end

  drill "結果が要らない仕事",
        "start_child は待たない。監視下に置くので、放置にならない。" do
    {:ok, sup} = Task.Supervisor.start_link()
    parent = self()

    {:ok, _pid} =
      Task.Supervisor.start_child(sup, fn -> send(parent, :sent) end)

    assert_receive message
    assert message == __(:sent)
  end

  drill "Agent", "状態だけを持つ簡単なプロセス。" do
    {:ok, pid} = Agent.start_link(fn -> [] end)
    assert Agent.update(pid, &["カレー" | &1]) == __(:ok)
    assert Agent.get(pid, & &1) == __(["カレー"])
  end

  drill "Agent の競合", "読み取りと書き込みを分けると、間に割り込まれる。" do
    {:ok, pid} = Agent.start_link(fn -> 0 end)
    a = Agent.get(pid, & &1)
    b = Agent.get(pid, & &1)
    Agent.update(pid, fn _ -> a + 1 end)
    Agent.update(pid, fn _ -> b + 1 end)
    assert Agent.get(pid, & &1) == __(1)
  end

  drill "1回にまとめる", "get_and_update は、返す値と次の状態を一度に決める。" do
    {:ok, pid} = Agent.start_link(fn -> 5 end)
    assert Agent.get_and_update(pid, fn n -> {n, n + 1} end) == __(5)
    assert Agent.get(pid, & &1) == __(6)
  end

  drill "ETS の表", "行はタプル。既定では、先頭の要素がキーになる。" do
    table = :ets.new(:votes, [:set, :public])
    assert :ets.insert(table, {"カレー", 1}) == __(true)
    assert :ets.lookup(table, "カレー") == __([{"カレー", 1}])
    assert :ets.lookup(table, "寿司") == __([])
  end

  drill "set は上書きする", "同じキーの行は1つだけ。bag なら複数持てる。" do
    set = :ets.new(:s, [:set])
    :ets.insert(set, {:a, 1})
    :ets.insert(set, {:a, 2})
    assert :ets.lookup(set, :a) == __(a: 2)

    bag = :ets.new(:b, [:bag])
    :ets.insert(bag, {:a, 1})
    :ets.insert(bag, {:a, 2})
    assert :ets.lookup(bag, :a) == __(a: 1, a: 2)
  end

  drill "ETS で数える", "update_counter は分割されないので、更新が失われない。" do
    table = :ets.new(:count, [:set, :public])

    1..50
    |> Enum.map(fn _ ->
      Task.async(fn ->
        for _ <- 1..100 do
          :ets.update_counter(table, :n, 1, {:n, 0})
        end
      end)
    end)
    |> Task.await_many()

    assert :ets.lookup(table, :n) == __(n: 5000)
  end

  drill "表の持ち主", "作ったプロセスが終わると、表も消える。" do
    parent = self()

    {pid, ref} =
      spawn_monitor(fn ->
        send(parent, {:table, :ets.new(:temp, [:public])})
      end)

    assert_receive {:table, table}
    assert_receive {:DOWN, ^ref, _, ^pid, _}
    Process.sleep(20)
    assert :ets.info(table) == __(:undefined)
  end

  drill "誰が書けるか",
        "既定は :protected。ほかのプロセスは、読めるが書けない。" do
    table = :ets.new(:guarded, [])
    :ets.insert(table, {:a, 1})

    result =
      Task.await(
        Task.async(fn ->
          read = :ets.lookup(table, :a)

          write =
            try do
              :ets.insert(table, {:a, 2})
            rescue
              ArgumentError -> :denied
            end

          {read, write}
        end)
      )

    assert result == __({[a: 1], :denied})
  end

  drill "道具を選ぶ", "状態の有無と、守りたい順番で決める。" do
    choose = fn
      "3つのAPIを同時に呼び、結果をまとめる" -> __(:task)
      "投票の受付と締切を、順番を守って処理する" -> __(:genserver)
      "多数のプロセスから、同じ表を頻繁に読む" -> __(:ets)
      "税込価格を計算する" -> __(:function)
    end

    assert choose.("3つのAPIを同時に呼び、結果をまとめる") == :task
    assert choose.("投票の受付と締切を、順番を守って処理する") == :genserver
    assert choose.("多数のプロセスから、同じ表を頻繁に読む") == :ets
    assert choose.("税込価格を計算する") == :function
  end
end
