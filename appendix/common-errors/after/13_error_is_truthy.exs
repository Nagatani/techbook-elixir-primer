case File.read("ない設定.txt") do
  {:ok, _text} -> IO.puts("設定を読めた")
  {:error, _reason} -> IO.puts("設定がない")
end
