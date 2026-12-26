defmodule Poll do
  @enforce_keys [:title, :options]
  defstruct [:title, :options, status: :open, votes: %{}]

  def new(title, options) when length(options) >= 2 do
    {:ok, %Poll{title: title, options: options}}
  end

  def new(_title, _options), do: {:error, :too_few_options}

  def vote(%Poll{status: :closed}, _voter, _option) do
    {:error, :closed}
  end

  def vote(%Poll{} = poll, voter, option) do
    if option in poll.options do
      {:ok, %{poll | votes: Map.put(poll.votes, voter, option)}}
    else
      {:error, :unknown_option}
    end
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

with {:ok, poll} <- Poll.new("昼食", ["カレー", "寿司"]),
     {:ok, poll} <- Poll.vote(poll, "花子", "寿司") do
  IO.inspect(Poll.results(poll))
  IO.inspect(Poll.vote(poll, "太郎", "ピザ"))
  IO.inspect(Poll.vote(Poll.close(poll), "太郎", "寿司"))
end

IO.inspect(Poll.new("昼食", ["カレー"]))
