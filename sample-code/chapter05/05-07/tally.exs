defmodule Tally do
  # 0票の選択肢も含めて、票の多い順に並べる
  def results(votes, options) do
    counts =
      Enum.frequencies_by(votes, fn {_voter, option} -> option end)

    options
    |> Enum.map(&{&1, Map.get(counts, &1, 0)})
    |> Enum.sort_by(fn {_option, count} -> count end, :desc)
  end
end

votes = [{"花子", "寿司"}, {"太郎", "カレー"}, {"次郎", "寿司"}]

for {option, count} <- Tally.results(votes, ["カレー", "寿司", "そば"]) do
  IO.puts("#{option}: #{count}票")
end
