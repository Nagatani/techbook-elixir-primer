Logger.configure(level: :none)

defmodule Room do
  use Agent

  def start_link(id) do
    Agent.start_link(fn -> 0 end, name: name(id))
  end

  def name(id), do: {:via, Registry, {Rooms, id}}

  # 部屋を落とし、立て直されるのを待つ
  def crash(id) do
    with [{pid, _}] <- Registry.lookup(Rooms, id) do
      Process.exit(pid, :kill)
      Process.sleep(20)
    end
  end
end

defmodule Check do
  # 部屋1だけを4回落とし、ほかの9部屋が無事かを数える
  def run(label, child_spec) do
    {:ok, sup} = DynamicSupervisor.start_link(max_restarts: 3)
    Process.unlink(sup)

    for id <- 1..10 do
      {:ok, _} = DynamicSupervisor.start_child(sup, child_spec.(id))
    end

    for _ <- 1..4, do: Room.crash(1)

    alive = Enum.count(2..10, &(Registry.lookup(Rooms, &1) != []))
    IO.puts("#{label}: ほかの9部屋のうち、無事なのは#{alive}部屋")
    if Process.alive?(sup), do: DynamicSupervisor.stop(sup)
  end
end

{:ok, _} = Registry.start_link(keys: :unique, name: Rooms)

# すべての部屋を、1つのスーパーバイザーが直接見る
Check.run("直接の子にする", fn id -> {Room, id} end)

# 部屋ごとに、専用のスーパーバイザーを挟む
Check.run("専用の監視役を挟む", fn id ->
  %{
    id: id,
    type: :supervisor,
    restart: :temporary,
    start:
      {Supervisor, :start_link, [[{Room, id}], [strategy: :one_for_one]]}
  }
end)
