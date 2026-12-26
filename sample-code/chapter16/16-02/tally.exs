# Mixプロジェクトなら、src/ に置くだけでコンパイルされる
{:ok, :tally, code} = :compile.file(~c"tally.erl", [:binary])
{:module, :tally} = :code.load_binary(:tally, ~c"tally.erl", code)

{:ok, pid} = :tally.start_link()
:tally.vote(pid, "カレー")
:tally.vote(pid, "カレー")
IO.inspect(:tally.votes(pid), label: "ErlangのGenServer")

# 監視ツリーの子にもできる
child = %{id: :tally, start: {:tally, :start_link, []}}
{:ok, sup} = Supervisor.start_link([child], strategy: :one_for_one)
IO.inspect(Supervisor.count_children(sup).active, label: "子の数")
