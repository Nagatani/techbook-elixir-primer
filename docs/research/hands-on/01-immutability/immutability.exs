original = ["Java", "Kotlin"]
added = ["Elixir" | original]
IO.inspect(original, label: "original")
IO.inspect(added, label: "added")

# 関数は、作られた時点の値を覚えている
x = 1
show = fn -> x end
x = 2
IO.puts("x: #{x}, show.(): #{show.()}")

# Javaの癖で書いた、うまくいかない合計（警告が出る）
total = 0
Enum.each([1, 2, 3], fn n -> total = total + n end)
IO.puts("Enum.each: #{total}")

# 結果を値として受け取る
IO.puts(
  "Enum.reduce: #{Enum.reduce([1, 2, 3], 0, fn n, acc -> acc + n end)}"
)
