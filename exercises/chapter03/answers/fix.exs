winner = "寿司"

judge = fn option ->
  case option do
    # いまの winner と比べるので、^ を付ける
    ^winner -> "#{option}: 当選"
    _ -> "#{option}: 落選"
  end
end

IO.puts(judge.("寿司"))
IO.puts(judge.("カレー"))

closed = true
# if の結果を、外で受け取る
message = if closed, do: "締め切りました", else: "受付中"
IO.puts(message)
