case File.read("ない設定.txt") do
  {:ok, text} -> IO.puts(text)
  {:error, reason} -> IO.puts("読めない: #{reason}")
end
