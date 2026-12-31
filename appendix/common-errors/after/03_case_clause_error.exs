text = "20歳"

case Integer.parse(text) do
  {age, ""} -> IO.puts("#{age}歳として受け付ける")
  {_age, rest} -> IO.puts("余分な文字がある: #{rest}")
  :error -> IO.puts("数ではない")
end
