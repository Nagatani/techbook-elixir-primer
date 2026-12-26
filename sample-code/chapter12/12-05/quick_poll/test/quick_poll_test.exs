defmodule QuickPollTest do
  # アプリケーションの監視ツリーを共有するが、idを分ければ混ざらない
  use ExUnit.Case, async: true

  # 強制終了の記録を、失敗したときだけ表示する
  @moduletag :capture_log

  setup do
    id = "poll-#{System.unique_integer([:positive])}"
    :ok = QuickPoll.open(id, "昼食", ["カレー", "寿司"])
    on_exit(fn -> QuickPoll.stop(id) end)
    %{id: id}
  end

  test "idで投票できる", %{id: id} do
    assert QuickPoll.vote(id, "花子", "寿司") == :ok
    assert QuickPoll.results(id) == {:ok, [{"寿司", 1}, {"カレー", 0}]}
  end

  test "同じidでは開けず、無いidは見つからない", %{id: id} do
    assert QuickPoll.open(id, "夕食", ["鍋", "麺"]) ==
             {:error, :already_open}

    assert QuickPoll.vote("missing", "花子", "鍋") ==
             {:error, :not_found}
  end

  test "落ちたサーバーは、空の投票で立て直される", %{id: id} do
    :ok = QuickPoll.vote(id, "花子", "寿司")
    old = crash(id)

    wait_until(fn -> match?({:ok, pid} when pid != old, find(id)) end)
    assert QuickPoll.results(id) == {:ok, [{"カレー", 0}, {"寿司", 0}]}
  end

  test "1つの投票が落ち続けても、ほかの投票は無事", %{id: id} do
    broken = id <> "-broken"
    :ok = QuickPoll.open(broken, "夕食", ["鍋", "麺"])
    :ok = QuickPoll.vote(id, "花子", "寿司")

    # 既定の上限（5秒間に3回）を超えると、その投票だけが終わる
    for _ <- 1..3 do
      old = crash(broken)

      wait_until(fn ->
        match?({:ok, pid} when pid != old, find(broken))
      end)
    end

    {:ok, pid} = find(broken)
    {:links, links} = Process.info(pid, :links)
    refs = Enum.map(links, &Process.monitor/1)
    crash(broken)
    # 専用のスーパーバイザーも終わるのを待つ
    assert_receive {:DOWN, ref, :process, _, :shutdown}
    assert ref in refs

    assert find(broken) == {:error, :not_found}
    assert QuickPoll.results(id) == {:ok, [{"寿司", 1}, {"カレー", 0}]}
  end

  defp find(id), do: QuickPoll.find(id)

  # 強制終了し、終わったことを確かめてから戻る
  defp crash(id) do
    {:ok, pid} = find(id)
    ref = Process.monitor(pid)
    Process.exit(pid, :kill)
    assert_receive {:DOWN, ^ref, :process, ^pid, :killed}
    pid
  end

  # 再起動の完了はメッセージで届かないので、短い間隔で確かめ直す
  defp wait_until(check, tries \\ 200)
  defp wait_until(_check, 0), do: flunk("待っても条件を満たさない")

  defp wait_until(check, tries) do
    unless check.() do
      Process.sleep(5)
      wait_until(check, tries - 1)
    end
  end
end
