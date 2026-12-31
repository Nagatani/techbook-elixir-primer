ExUnit.start()

defmodule Poll do
  defstruct [:title, status: :open, votes: %{}]

  def new(title), do: %Poll{title: title}

  def vote(%Poll{status: :closed}, _voter, _option),
    do: {:error, :closed}

  def vote(%Poll{} = poll, voter, option) do
    {:ok, %{poll | votes: Map.put(poll.votes, voter, option)}}
  end

  def close(%Poll{} = poll), do: %{poll | status: :closed}
end

defmodule PollTest do
  use ExUnit.Case, async: true

  setup do
    %{poll: Poll.new("昼食")}
  end

  test "投票できる", %{poll: poll} do
    # 新しい値は、戻り値で受け取る
    assert {:ok, voted} = Poll.vote(poll, "花子", "寿司")
    assert voted.votes == %{"花子" => "寿司"}
  end

  test "締め切ったあとは断る", %{poll: poll} do
    closed = Poll.close(poll)
    assert Poll.vote(closed, "花子", "寿司") == {:error, :closed}
  end
end
