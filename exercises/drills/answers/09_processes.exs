defmodule Drill.Processes do
  use Drill, title: "プロセスとメッセージ", chapter: 9

  drill "自分に送る", "手紙はメールボックスに入り、receive で取り出す。" do
    send(self(), {:hello, "花子"})

    text =
      receive do
        {:hello, name} -> "こんにちは、#{name}"
      end

    assert text == __("こんにちは、花子")
  end

  drill "send の戻り値", "send は待たず、送ったメッセージをそのまま返す。" do
    assert send(self(), :ping) == __(:ping)
  end

  drill "別のプロセスから返事をもらう",
        "返事の宛先として、自分のpidを渡す。" do
    parent = self()
    child = spawn(fn -> send(parent, {:from, self(), 1 + 2}) end)
    assert_receive {:from, ^child, answer}
    assert answer == __(3)
  end

  drill "self() の落とし穴",
        "spawn の中の self() は、新しいプロセスのpidになる。" do
    parent = self()
    spawn(fn -> send(parent, {:same?, self() == parent}) end)
    assert_receive {:same?, same}
    assert same == __(false)
  end

  drill "届いた順", "1つのプロセスから送ったものは、送った順に届く。" do
    send(self(), 1)
    send(self(), 2)

    first =
      receive do
        n -> n
      end

    assert first == __(1)
  end

  drill "選んで受け取る", "合わない手紙は、メールボックスに残る。" do
    send(self(), {:low, "後で"})
    send(self(), {:high, "急ぎ"})

    got =
      receive do
        {:high, text} -> text
      end

    assert got == __("急ぎ")

    assert Process.info(self(), :message_queue_len) ==
             __({:message_queue_len, 1})
  end

  drill "待つ時間を決める", "after を付けないと、届くまでずっと待つ。" do
    result =
      receive do
        :never -> :got
      after
        10 -> :timeout
      end

    assert result == __(:timeout)
  end

  drill "0ミリ秒待つ", "すでに届いている手紙だけを確かめるときに使う。" do
    check = fn ->
      receive do
        n -> n
      after
        0 -> :empty
      end
    end

    send(self(), 7)
    assert check.() == __(7)
    assert check.() == __(:empty)
  end

  defmodule Counter do
    def start(n), do: spawn(fn -> loop(n) end)

    def value(pid) do
      ref = make_ref()
      send(pid, {:value, self(), ref})

      receive do
        {^ref, n} -> n
      after
        1000 -> :timeout
      end
    end

    defp loop(n) do
      receive do
        :increment ->
          loop(n + 1)

        {:value, from, ref} ->
          send(from, {ref, n})
          loop(n)

        :stop ->
          :ok
      end
    end
  end

  drill "再帰で状態を持つ", "新しい状態を引数にして、自分を呼び続ける。" do
    pid = Counter.start(10)
    send(pid, :increment)
    send(pid, :increment)
    assert Counter.value(pid) == __(12)
  end

  drill "ループを抜ける", "自分を呼ばなければ関数が終わり、プロセスも終わる。" do
    pid = Counter.start(0)
    ref = Process.monitor(pid)
    send(pid, :stop)
    assert_receive {:DOWN, ^ref, :process, ^pid, reason}
    assert reason == __(:normal)
    assert Process.alive?(pid) == __(false)
  end

  drill "いない相手に送る", "エラーにならない。届いたかどうかもわからない。" do
    pid = spawn(fn -> :ok end)
    ref = Process.monitor(pid)
    assert_receive {:DOWN, ^ref, _, _, _}
    assert send(pid, :hello) == __(:hello)
  end

  drill "いない名前に送る", "登録されていない名前では ArgumentError になる。" do
    name = Enum.random([:nobody_here])
    assert_raise __(ArgumentError), fn -> send(name, :hello) end
  end

  drill "失敗は広がらない", "spawn だけなら、相手が落ちても自分は動き続ける。" do
    pid = spawn(fn -> exit(:boom) end)
    ref = Process.monitor(pid)
    assert_receive {:DOWN, ^ref, :process, ^pid, _reason}
    assert Process.alive?(self()) == __(true)
  end

  drill "異常終了の理由", "モニターは、終わった理由を手紙で知らせる。" do
    {pid, ref} = spawn_monitor(fn -> exit(:boom) end)
    assert_receive {:DOWN, ^ref, :process, ^pid, reason}
    assert reason == __(:boom)
  end

  drill "手紙を送る時期を予約する", "send_after は、指定した時間が過ぎると送る。" do
    Process.send_after(self(), :tick, 20)
    refute_received :tick
    assert_receive message, 500
    assert message == __(:tick)
  end

  drill "渡した値は独立している", "相手が変換しても、手元の値は変わらない。" do
    votes = %{"カレー" => 1}
    parent = self()
    spawn(fn -> send(parent, Map.put(votes, "カレー", 99)) end)
    assert_receive changed
    assert changed["カレー"] == __(99)
    assert votes["カレー"] == __(1)
  end

  drill "結果を集める", "それぞれのpidを目印にすれば、頼んだ順にそろえられる。" do
    parent = self()

    pids =
      for n <- 1..3 do
        spawn(fn ->
          Process.sleep(30 - n * 10)
          send(parent, {self(), n * n})
        end)
      end

    results =
      for pid <- pids do
        receive do
          {^pid, value} -> value
        end
      end

    assert results == __([1, 4, 9])
  end

  drill "自分で書く", "受け取った数を2倍にして、送り主に返すプロセスを作る。" do
    pid =
      spawn(fn ->
        receive do
          {:double, from, n} -> __(send(from, {:result, n * 2}))
        end
      end)

    send(pid, {:double, self(), 21})
    assert_receive {:result, 42}
  end
end
