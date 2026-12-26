Logger.configure(level: :none)

for name <- [:poll_server, :poll_sup] do
  file = ~c"#{name}.erl"
  {:ok, ^name, code} = :compile.file(file, [:binary])
  {:module, ^name} = :code.load_binary(name, file, code)
end

{:ok, sup} = :poll_sup.start_link(["カレー", "寿司"])

IO.inspect(:poll_server.vote("花子", "寿司"), label: "花子")
IO.inspect(:poll_server.vote("太郎", "ピザ"), label: "太郎")
IO.inspect(:poll_server.votes(), label: "票")

# Elixirの道具が、Erlangのプロセスにもそのまま使える
[{id, pid, _type, _modules}] = Supervisor.which_children(sup)
Process.exit(pid, :kill)
Process.sleep(50)
IO.inspect(Process.whereis(id) != pid, label: "置き換わったか")
IO.inspect(GenServer.call(:poll_server, :votes), label: "再起動のあと")
