limit = 10

if limit < 20 do
  limit = 20
  IO.puts("ifのなか: #{limit}")
end

IO.puts("ifのあと: #{limit}")

# 分岐の結果を、値として受け取る
limit = if limit < 20, do: 20, else: limit
IO.puts("受け取ったあと: #{limit}")
