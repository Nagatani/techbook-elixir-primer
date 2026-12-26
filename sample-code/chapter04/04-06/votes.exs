defmodule Votes do
  # 投票先が選択肢になければ、元の票をそのまま返す
  def add(votes, options, {_voter, option} = vote) do
    if option in options, do: [vote | votes], else: votes
  end

  def count(votes, option) do
    votes
    |> Enum.filter(fn {_voter, voted} -> voted == option end)
    |> length()
  end
end

options = ["カレー", "寿司"]

votes =
  []
  |> Votes.add(options, {"花子", "寿司"})
  |> Votes.add(options, {"太郎", "寿司"})
  |> Votes.add(options, {"次郎", "ピザ"})

IO.puts("寿司: #{Votes.count(votes, "寿司")}票")
IO.puts("カレー: #{Votes.count(votes, "カレー")}票")
IO.puts("受け付けた票: #{length(votes)}件")
