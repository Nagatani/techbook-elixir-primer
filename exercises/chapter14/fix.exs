# 課題2: テストが2件失敗する。本体ではなく、テストのほうを直す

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
    Poll.vote(poll, "花子", "寿司")
    assert poll.votes == %{"花子" => "寿司"}
  end

  test "締め切ったあとは断る", %{poll: poll} do
    assert Poll.vote(Poll.close(poll), "花子", "寿司") == :closed
  end
end
