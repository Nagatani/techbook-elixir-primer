measure = fn label, fun ->
  {time, _result} = :timer.tc(fun)
  IO.puts("#{label}: #{Float.round(time / 1000, 1)}ミリ秒")
end

numbers = Enum.to_list(1..20_000)

measure.("最後に足す", fn ->
  Enum.reduce(numbers, [], fn n, acc -> acc ++ [n] end)
end)

measure.("先頭に足して、最後に逆順", fn ->
  numbers
  |> Enum.reduce([], fn n, acc -> [n | acc] end)
  |> Enum.reverse()
end)
