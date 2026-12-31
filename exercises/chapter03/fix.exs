# 課題2: 間違いが2つある。直して、見本と同じ出力にする

winner = "寿司"

judge = fn option ->
  case option do
    winner -> "#{option}: 当選"
    _ -> "#{option}: 落選"
  end
end

IO.puts(judge.("寿司"))
IO.puts(judge.("カレー"))

closed = true
message = "受付中"
if closed, do: message = "締め切りました"
IO.puts(message)
