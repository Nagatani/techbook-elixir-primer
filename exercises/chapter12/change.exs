# 課題3: 同じ部屋を2回開いたら {:error, :already_open} を返し、
# 部屋を探す find/1 を足す

defmodule Room do
  use GenServer, restart: :transient

  def start_link(id) do
    GenServer.start_link(__MODULE__, id, name: name(id))
  end

  def name(id), do: {:via, Registry, {Rooms, id}}

  @impl true
  def init(id), do: {:ok, id}
end

{:ok, _sup} =
  Supervisor.start_link(
    [
      {Registry, keys: :unique, name: Rooms},
      {DynamicSupervisor, name: RoomSup}
    ],
    strategy: :rest_for_one
  )

defmodule Rooms.Door do
  def open(id), do: DynamicSupervisor.start_child(RoomSup, {Room, id})
end

{:ok, _pid} = Rooms.Door.open("昼食")
IO.inspect(elem(Rooms.Door.open("昼食"), 0))
# 書けたら、次の3行の先頭の # を消す
# IO.inspect(Rooms.Door.open("昼食"))
# IO.inspect(elem(Rooms.Door.find("昼食"), 0))
# IO.inspect(Rooms.Door.find("夕食"))
