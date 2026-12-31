file = Path.join(__DIR__, "change.erl")
{:ok, module, code} = :compile.file(~c"#{file}", [:binary, :report])
{:module, ^module} = :code.load_binary(module, ~c"#{file}", code)

votes = [{"カレー", 1}, {"寿司", 3}, {"そば", 2}]
IO.inspect(:change.total(votes))
IO.puts(:change.top(votes))
