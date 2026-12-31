votes = [{"寿司", 12}, {"カレー", 30}, {"ラーメン", 0}]

names =
  votes
  |> Enum.filter(fn {_option, n} -> n > 0 end)
  |> Enum.sort_by(fn {_option, n} -> n end, :desc)
  |> Enum.map(fn {option, _n} -> option end)

IO.inspect(names)
