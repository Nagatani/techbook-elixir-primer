defmodule VoteCount do
  def start, do: :ets.new(:votes, [:named_table, :public])

  # 読み取りと更新を、1回の操作で済ませる
  def add(option) do
    :ets.update_counter(:votes, option, 1, {option, 0})
  end

  def get(option) do
    case :ets.lookup(:votes, option) do
      [{^option, count}] -> count
      [] -> 0
    end
  end
end

VoteCount.start()

1..100
|> Enum.map(fn _ ->
  Task.async(fn ->
    for _ <- 1..100, do: VoteCount.add("寿司")
  end)
end)
|> Task.await_many()

IO.inspect(VoteCount.get("寿司"))
IO.inspect(VoteCount.get("カレー"))
