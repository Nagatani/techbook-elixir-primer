# 投票の計算。プロセスを知らない、純粋な関数だけで書く。
# 2番以降のすべての段階が、このファイルを使う。
defmodule Poll do
  @enforce_keys [:title, :options]
  defstruct [:title, :options, status: :open, votes: %{}]

  def new(title, options) when length(options) >= 2 do
    {:ok, %__MODULE__{title: title, options: options}}
  end

  def new(_title, _options), do: {:error, :too_few_options}

  def vote(%__MODULE__{status: :closed}, _voter, _option) do
    {:error, :closed}
  end

  # 投票者ごとに1票。もう一度投票すると、選び直しになる
  def vote(%__MODULE__{} = poll, voter, option) do
    if option in poll.options do
      {:ok, %{poll | votes: Map.put(poll.votes, voter, option)}}
    else
      {:error, :unknown_option}
    end
  end

  def close(%__MODULE__{} = poll), do: %{poll | status: :closed}

  # 0票の選択肢も含めて、票の多い順に並べる
  def results(%__MODULE__{} = poll) do
    counts = poll.votes |> Map.values() |> Enum.frequencies()

    poll.options
    |> Enum.map(&{&1, Map.get(counts, &1, 0)})
    |> Enum.sort_by(&elem(&1, 1), :desc)
  end
end
