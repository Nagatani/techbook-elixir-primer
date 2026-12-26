defmodule QuickPollTest do
  use ExUnit.Case
  doctest QuickPoll

  test "選択肢の名前と票数を並べる" do
    assert QuickPoll.label("そば", 12) == "そば: 12票"
  end
end
