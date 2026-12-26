options = ["カレー", "寿司"]
more = ["ラーメン" | options]
IO.inspect(options, label: "options")
IO.inspect(more, label: "more")

# 関数は、作られた時点の値を覚えている
limit = 10
show_limit = fn -> "上限は#{limit}票" end
limit = 20

IO.puts("いまの limit: #{limit}")
IO.puts(show_limit.())
