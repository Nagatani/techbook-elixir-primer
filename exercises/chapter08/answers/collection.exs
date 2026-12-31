defmodule Ballot do
  defstruct votes: []

  def new(votes), do: %Ballot{votes: votes}

  defimpl Enumerable do
    # 要素を1つずつ渡す仕事は、中のリストに任せる
    def reduce(ballot, acc, fun) do
      Enumerable.List.reduce(ballot.votes, acc, fun)
    end

    # 近道がないことを伝えると、Enum が reduce/3 で計算する
    def count(_ballot), do: {:error, __MODULE__}
    def member?(_ballot, _value), do: {:error, __MODULE__}
    def slice(_ballot), do: {:error, __MODULE__}
  end
end

ballot = Ballot.new(["寿司", "カレー", "寿司"])
IO.inspect(Enum.count(ballot))
IO.inspect(Enum.frequencies(ballot))
