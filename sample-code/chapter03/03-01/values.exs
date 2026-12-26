IO.inspect(10 / 2, label: "10 / 2")
IO.inspect(div(10, 3), label: "div(10, 3)")
IO.inspect(rem(10, 3), label: "rem(10, 3)")

IO.inspect(is_atom(:open), label: ":open はアトム")
IO.inspect(is_atom(true), label: "true はアトム")
IO.inspect(is_atom(nil), label: "nil はアトム")

# 偽として扱われるのは、false と nil だけ
IO.puts(if(0, do: "0は真", else: "0は偽"))
IO.puts(if("", do: "空文字列は真", else: "空文字列は偽"))
