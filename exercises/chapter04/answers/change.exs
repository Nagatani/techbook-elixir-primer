results = [{"寿司", 12}, {"カレー", 30}, {"ラーメン", 7}]

names =
  results
  |> Enum.sort_by(fn {_option, votes} -> votes end, :desc)
  |> Enum.take(2)
  |> Enum.map(fn {option, _votes} -> option end)

IO.inspect(names)
