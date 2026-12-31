# 課題3: change.erl に top/1 を足し、Elixir から呼び出す

file = Path.join(__DIR__, "change.erl")
{:ok, module, code} = :compile.file(~c"#{file}", [:binary, :report])
{:module, ^module} = :code.load_binary(module, ~c"#{file}", code)

votes = [{"カレー", 1}, {"寿司", 3}, {"そば", 2}]
IO.inspect(:change.total(votes))
# 書けたら、次の行の先頭の # を消す
# IO.puts(:change.top(votes))
