defmodule QuickPollTest do
  # 別のプロセスもデータベースを使うので、同時には実行しない
  use QuickPoll.DataCase, async: false
  import QuickPoll.PollHelpers

  @moduletag :capture_log

  setup do
    stop_polls_on_exit()
    %{id: create_poll()}
  end

  test "投票のプロセスが落ちても、票は残る", %{id: id} do
    :ok = QuickPoll.vote(id, "花子", "寿司")
    {:ok, old} = QuickPoll.ensure_started(id)
    ref = Process.monitor(old)
    Process.exit(old, :kill)
    assert_receive {:DOWN, ^ref, _, _, _}

    # 監視役が立て直す前でも後でも、同じ結果になる
    assert {:ok, poll} = QuickPoll.get(id)
    assert poll.votes == %{"花子" => "寿司"}
    assert {:ok, new} = QuickPoll.ensure_started(id)
    assert new != old
  end

  test "50人が同時に開いても、プロセスは1つ", %{id: id} do
    pids =
      1..50
      |> Task.async_stream(fn _ -> QuickPoll.ensure_started(id) end,
        max_concurrency: 50
      )
      |> Enum.map(fn {:ok, {:ok, pid}} -> pid end)

    assert pids |> Enum.uniq() |> length() == 1
  end

  test "無い投票では、プロセスも監視役も残らない" do
    assert QuickPoll.get(Ecto.UUID.generate()) == {:error, :not_found}

    assert DynamicSupervisor.count_children(QuickPoll.PollSupervisor).active ==
             0
  end

  test "票が入ると、購読している全員に届く", %{id: id} do
    :ok = QuickPoll.subscribe(id)
    :ok = QuickPoll.vote(id, "花子", "寿司")
    assert_receive {:poll_updated, %{votes: %{"花子" => "寿司"}}}
  end
end
