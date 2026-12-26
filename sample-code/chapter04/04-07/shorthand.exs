votes = 12

# 省略した形と、省略せずに書いた形
short = if votes > 10, do: "人気", else: "参加中"
long = if(votes > 10, [{:do, "人気"}, {:else, "参加中"}])
IO.inspect(short == long, label: "if")

short = String.split("カレー,,寿司", ",", trim: true)
long = String.split("カレー,,寿司", ",", [{:trim, true}])
IO.inspect(short == long, label: "最後の引数")

short = Enum.map([" カレー", "寿司 "], &String.trim/1)
long = Enum.map([" カレー", "寿司 "], fn s -> String.trim(s) end)
IO.inspect(short == long, label: "&")

short = %{title: "昼食"}
long = %{:title => "昼食"}
IO.inspect(short == long, label: "マップのキー")
