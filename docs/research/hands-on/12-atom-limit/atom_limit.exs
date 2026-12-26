count = fn -> :erlang.system_info(:atom_count) end

before = count.()
Enum.each(1..10_000, fn n -> String.to_atom("user_#{n}") end)
:erlang.garbage_collect()
IO.puts("増えたアトム: #{count.() - before}")

# すでにあるアトムにだけ変換する
try do
  String.to_existing_atom("this_atom_does_not_exist_yet")
rescue
  e in ArgumentError -> IO.puts("変換しない: #{inspect(e.__struct__)}")
end

if "--crash" in System.argv() do
  IO.puts("上限を超えるまでアトムを作ります")

  # try で囲んでも、VMの停止は防げない
  try do
    Enum.each(1..2_000_000, fn n -> String.to_atom("x_#{n}") end)
  rescue
    _ -> IO.puts("ここには来ない")
  end
end
