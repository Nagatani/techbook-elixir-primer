defmodule Poll do
  @enforce_keys [:title, :options]
  defstruct [:title, :options, status: :open, votes: %{}]

  def new(title, options), do: %Poll{title: title, options: options}

  # 投票者をキーにするので、もう一度投票すると選び直しになる
  def vote(%Poll{} = poll, voter, option) do
    %{poll | votes: Map.put(poll.votes, voter, option)}
  end

  def close(%Poll{} = poll), do: %{poll | status: :closed}

  # 0票の選択肢も含めて、票の多い順に並べる
  def results(%Poll{} = poll) do
    counts = poll.votes |> Map.values() |> Enum.frequencies()

    poll.options
    |> Enum.map(&{&1, Map.get(counts, &1, 0)})
    |> Enum.sort_by(&elem(&1, 1), :desc)
  end
end

poll =
  Poll.new("昼食", ["カレー", "寿司"])
  |> Poll.vote("花子", "カレー")
  |> Poll.vote("太郎", "寿司")
  |> Poll.vote("花子", "寿司")

IO.inspect(Poll.results(poll))
IO.inspect(Poll.close(poll).status)
