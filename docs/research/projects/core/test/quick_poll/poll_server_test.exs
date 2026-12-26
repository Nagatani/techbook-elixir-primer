defmodule QuickPoll.PollServerTest do
  # 名前を付けずに起動するので、同時に実行しても混ざらない
  use ExUnit.Case, async: true

  alias QuickPoll.{Poll, PollServer}

  # 外へ知らせる代わりに、テストのプロセスへ送る実装
  defmodule TestNotifier do
    @behaviour QuickPoll.Notifier

    @impl true
    def closed(poll, test_pid) do
      send(test_pid, {:closed, Poll.results(poll)})
      :ok
    end
  end

  defp start_poll(opts \\ []) do
    {:ok, poll} = Poll.new("昼食", ["カレー", "寿司"])
    opts = [poll: poll, notifier: {TestNotifier, self()}] ++ opts
    start_supervised!({PollServer, opts})
  end

  test "100人が同時に投票しても、票は失われない" do
    server = start_poll()

    1..100
    |> Task.async_stream(&PollServer.vote(server, "user#{&1}", "寿司"))
    |> Enum.each(fn result -> assert result == {:ok, :ok} end)

    assert PollServer.results(server) == [{"寿司", 100}, {"カレー", 0}]
  end

  test "締切の時刻になると、結果を知らせる" do
    # 待ち時間を決め打ちせず、知らせが届くのを待つ
    server = start_poll(close_after: 10)
    assert_receive {:closed, [{"カレー", 0}, {"寿司", 0}]}
    assert PollServer.vote(server, "花子", "寿司") == {:error, :closed}
  end

  test "2回締め切っても、知らせは1回だけ" do
    server = start_poll()
    :ok = PollServer.close(server)
    :ok = PollServer.close(server)
    assert_received {:closed, _}
    refute_received {:closed, _}
  end
end
