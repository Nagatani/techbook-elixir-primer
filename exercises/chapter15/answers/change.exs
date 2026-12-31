defmodule Poll do
  @type t :: %Poll{
          title: String.t(),
          votes: %{String.t() => String.t()}
        }
  defstruct [:title, votes: %{}]

  @spec new(String.t()) :: t()
  def new(title), do: %Poll{title: title}

  @spec vote(t(), String.t(), String.t()) :: t()
  def vote(%Poll{} = poll, voter, option) do
    %{poll | votes: Map.put(poll.votes, voter, option)}
  end

  @spec count(t(), String.t()) :: non_neg_integer()
  def count(%Poll{} = poll, option) do
    Enum.count(poll.votes, fn {_voter, voted} -> voted == option end)
  end
end

poll = Poll.new("昼食") |> Poll.vote("花子", "寿司")
IO.inspect(Poll.count(poll, "寿司"))
