# 課題2: Erlangの関数に渡す値の種類が違う。直して、見本と同じ出力にする

# 文字列を、1文字ずつの並びとして逆順にするつもり
IO.puts(:lists.reverse("abc"))

# 文字リストが返ってくるので、文字列の "3" と同じにならない
IO.inspect(:erlang.integer_to_list(3) == "3")
