defmodule Order do
  # 広い条件を先に書いてしまった例
  def rank(votes) when votes >= 0, do: "参加中"
  def rank(votes) when votes >= 100, do: "人気"
end

IO.puts(Order.rank(500))
