text = "20歳"

case Integer.parse(text) do
  {age, ""} -> IO.puts("#{age}歳として受け付ける")
  :error -> IO.puts("数ではない")
end
