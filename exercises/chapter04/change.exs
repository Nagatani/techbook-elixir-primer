# 課題3: 入れ子の呼び出しを、パイプ演算子で書き直す。
# 終わったら、票の多い2件だけを表示するように変える

results = [{"寿司", 12}, {"カレー", 30}, {"ラーメン", 7}]

names =
  Enum.map(
    Enum.sort_by(results, fn {_option, votes} -> votes end, :desc),
    fn {option, _votes} -> option end
  )

IO.inspect(names)
