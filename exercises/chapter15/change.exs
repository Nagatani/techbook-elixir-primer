# 課題3: @type と @spec を足す。動きは変えない

defmodule Poll do
  defstruct [:title, votes: %{}]

  def new(title), do: %Poll{title: title}

  def vote(%Poll{} = poll, voter, option) do
    %{poll | votes: Map.put(poll.votes, voter, option)}
  end

  def count(%Poll{} = poll, option) do
    Enum.count(poll.votes, fn {_voter, voted} -> voted == option end)
  end
end

poll = Poll.new("昼食") |> Poll.vote("花子", "寿司")
IO.inspect(Poll.count(poll, "寿司"))
