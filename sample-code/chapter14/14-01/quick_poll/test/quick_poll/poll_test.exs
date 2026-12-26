defmodule QuickPoll.PollTest do
  use ExUnit.Case, async: true
  doctest QuickPoll.Poll

  alias QuickPoll.Poll

  setup do
    {:ok, poll} = Poll.new("昼食", ["カレー", "寿司"])
    %{poll: poll}
  end

  describe "vote/3" do
    test "無い選択肢は断る", %{poll: poll} do
      assert Poll.vote(poll, "花子", "ラーメン") ==
               {:error, :unknown_option}
    end

    test "締め切ったあとは断る", %{poll: poll} do
      closed = Poll.close(poll)
      assert Poll.vote(closed, "花子", "寿司") == {:error, :closed}
    end

    test "元の投票は変わらない", %{poll: poll} do
      {:ok, _new_poll} = Poll.vote(poll, "花子", "寿司")
      assert poll.votes == %{}
    end
  end
end
