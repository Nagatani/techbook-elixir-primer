# 課題2: 読み込んでいる fix.erl のほうを直す

file = Path.join(__DIR__, "fix.erl")
{:ok, module, code} = :compile.file(~c"#{file}", [:binary, :report])
{:module, ^module} = :code.load_binary(module, ~c"#{file}", code)

IO.puts(:fix.label("寿司", 3))
