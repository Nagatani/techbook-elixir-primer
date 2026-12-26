defmodule Ranking do
  # 並べ方を、関数として受け取る
  def sort(results, key), do: Enum.sort_by(results, key)
end

results = [{"寿司", 12}, {"カレー", 30}, {"ラーメン", 7}]

by_votes = fn {_option, votes} -> votes end
IO.inspect(Ranking.sort(results, by_votes), label: "票の少ない順")

# & は、短い関数を書くための記法。&1 は1つ目の引数
IO.inspect(Ranking.sort(results, &elem(&1, 1)), label: "同じ意味")
IO.inspect(Ranking.sort(results, &(-elem(&1, 1))), label: "多い順")

# 名前の付いた関数を渡すときは、引数の数も書く
IO.inspect(Enum.map(["寿司", "カレー"], &String.length/1), label: "文字数")

# 変数に入れた関数は、点を付けて呼ぶ
IO.puts(by_votes.({"そば", 5}))
