expected = "寿司"

# ^ がないと、expected は新しい値に束縛される
case "カレー" do
  expected -> IO.puts("^なし: #{expected}に合った")
end

# ^ を付けると、いまの値と比べる
case "カレー" do
  ^expected -> IO.puts("^あり: 寿司だった")
  other -> IO.puts("^あり: #{other}は寿司ではない")
end
