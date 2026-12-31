# 数を受け取り、文字列を返す関数を、変数に入れる
label = fn votes -> "#{votes}票" end

# 自分で呼ぶ
IO.inspect(label.(12))

# Enum.map に渡し、要素の数だけ呼んでもらう
IO.inspect(Enum.map([12, 30, 7], label))

# 同じ関数を、& で短く書く
IO.inspect(Enum.map([12, 30, 7], &"#{&1}票"))
