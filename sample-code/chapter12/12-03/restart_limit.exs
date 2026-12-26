Logger.configure(level: :none)

defmodule Room do
  use Agent

  def start_link(id), do: Agent.start_link(fn -> 0 end, name: name(id))
  def alive?(id), do: GenServer.whereis(name(id)) != nil

  # 部屋を落とし、立て直されるのを待つ
  def crash(id) do
    if pid = GenServer.whereis(name(id)), do: Process.exit(pid, :kill)
    Process.sleep(20)
  end

  defp name(id), do: {:via, Registry, {Rooms, id}}
end

run = fn label, child_spec ->
  {:ok, sup} = DynamicSupervisor.start_link(max_restarts: 3)
  Process.unlink(sup)

  for id <- 1..10 do
    {:ok, _} = DynamicSupervisor.start_child(sup, child_spec.(id))
  end

  # 部屋1だけを4回落とし、ほかの9部屋が無事かを数える
  for _ <- 1..4, do: Room.crash(1)
  IO.puts("#{label}: 無事な部屋 #{Enum.count(2..10, &Room.alive?/1)}")
  if Process.alive?(sup), do: DynamicSupervisor.stop(sup)
end

{:ok, _} = Registry.start_link(keys: :unique, name: Rooms)

run.("直接の子にする", fn id -> {Room, id} end)

run.("専用の監視役を挟む", fn id ->
  start =
    {Supervisor, :start_link, [[{Room, id}], [strategy: :one_for_one]]}

  %{id: id, type: :supervisor, restart: :temporary, start: start}
end)
