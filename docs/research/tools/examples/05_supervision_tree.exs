Code.require_file("../lib/see.exs", __DIR__)
Logger.configure(level: :none)

defmodule Room do
  use Agent
  def start_link(name), do: Agent.start_link(fn -> [] end, name: name)
end

rooms = %{
  id: Rooms,
  type: :supervisor,
  start:
    {Supervisor, :start_link,
     [
       [
         Supervisor.child_spec({Room, :room_a}, id: :room_a),
         Supervisor.child_spec({Room, :room_b}, id: :room_b)
       ],
       [strategy: :one_for_one, name: Rooms]
     ]}
}

children = [{Task.Supervisor, name: Jobs}, rooms]
opts = [strategy: :one_for_one, name: App]
{:ok, _} = Supervisor.start_link(children, opts)

IO.puts("はじめの状態")
See.tree(App)

Process.exit(Process.whereis(:room_a), :kill)
Process.sleep(50)

# room_a のpidだけが変わる
IO.puts("\nroom_a を落としたあと")
See.tree(App)
