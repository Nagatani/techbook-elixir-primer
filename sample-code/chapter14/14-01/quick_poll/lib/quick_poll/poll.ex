defmodule QuickPoll.Poll do
  @moduledoc """
  投票の決まり。プロセスもデータベースも知らない、純粋な関数だけを置く。
  """

  @enforce_keys [:title, :options]
  defstruct [:title, :options, status: :open, votes: %{}]

  @type t :: %__MODULE__{
          title: String.t(),
          options: [String.t()],
          status: :open | :closed,
          votes: %{optional(String.t()) => String.t()}
        }

  @doc """
  投票を作る。選択肢は2つ以上必要。

      iex> {:ok, poll} = QuickPoll.Poll.new("昼食", ["カレー", "寿司"])
      iex> poll.status
      :open

      iex> QuickPoll.Poll.new("昼食", ["カレー"])
      {:error, :too_few_options}
  """
  @spec new(String.t(), [String.t()]) ::
          {:ok, t()} | {:error, :too_few_options}
  def new(title, options) when length(options) >= 2 do
    {:ok, %__MODULE__{title: title, options: options}}
  end

  def new(_title, _options), do: {:error, :too_few_options}

  @doc """
  票を入れる。同じ人がもう一度投票すると、選び直しになる。

      iex> {:ok, poll} = QuickPoll.Poll.new("昼食", ["カレー", "寿司"])
      iex> {:ok, poll} = QuickPoll.Poll.vote(poll, "花子", "カレー")
      iex> {:ok, poll} = QuickPoll.Poll.vote(poll, "花子", "寿司")
      iex> QuickPoll.Poll.results(poll)
      [{"寿司", 1}, {"カレー", 0}]
  """
  @spec vote(t(), String.t(), String.t()) ::
          {:ok, t()} | {:error, :closed | :unknown_option}
  def vote(%__MODULE__{status: :closed}, _voter, _option) do
    {:error, :closed}
  end

  def vote(%__MODULE__{} = poll, voter, option) do
    if option in poll.options do
      {:ok, %{poll | votes: Map.put(poll.votes, voter, option)}}
    else
      {:error, :unknown_option}
    end
  end

  @doc "締め切る。"
  @spec close(t()) :: t()
  def close(%__MODULE__{} = poll), do: %{poll | status: :closed}

  @doc "0票の選択肢も含めて、票の多い順に並べる。"
  @spec results(t()) :: [{String.t(), non_neg_integer()}]
  def results(%__MODULE__{} = poll) do
    counts = poll.votes |> Map.values() |> Enum.frequencies()

    poll.options
    |> Enum.map(&{&1, Map.get(counts, &1, 0)})
    |> Enum.sort_by(&elem(&1, 1), :desc)
  end
end
