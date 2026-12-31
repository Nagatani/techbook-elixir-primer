# :lists の関数には、文字リストを渡す
IO.puts(:lists.reverse(~c"abc"))

# 文字列を返す関数を選ぶ。to_string/1 で変換してもよい
IO.inspect(:erlang.integer_to_binary(3) == "3")
