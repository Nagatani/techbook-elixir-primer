file = Path.join(__DIR__, "closing.erl")
{:ok, module, code} = :compile.file(~c"#{file}", [:binary, :report])
{:module, ^module} = :code.load_binary(module, ~c"#{file}", code)

{:ok, _pid} = :closing.start_link(["カレー", "寿司"])
IO.inspect(:closing.vote("花子", "寿司"))
IO.inspect(:closing.close())
IO.inspect(:closing.vote("太郎", "カレー"))
