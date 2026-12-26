case File.read("settings.txt") do
  {:ok, text} -> IO.puts("読めた: #{text}")
  {:error, :enoent} -> IO.puts("設定がないので、既定の値を使う")
  {:error, reason} -> IO.puts("読めない: #{reason}")
end

# ! の付いた版は、失敗すると例外を投げる
try do
  File.read!("settings.txt")
rescue
  e in File.Error -> IO.puts("例外: #{e.reason}")
end
