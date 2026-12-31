# 課題1: 実行する前に、4つの結果を紙に書く

{first, second} = {1, {2, 3}}
IO.inspect(first, label: "ア")
IO.inspect(second, label: "イ")

limit = 10
show = fn -> limit end
limit = 20
IO.inspect({limit, show.()}, label: "ウ")

result =
  case {:ok, 0} do
    {:ok, votes} when votes > 0 -> "票がある"
    {:ok, _} -> "まだ票がない"
    _ -> "読めない"
  end

IO.inspect(result, label: "エ")
