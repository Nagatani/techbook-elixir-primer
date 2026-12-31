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
  def open(id) do
    case DynamicSupervisor.start_child(RoomSup, {Room, id}) do
      {:ok, pid} -> {:ok, pid}
      # 同じ名前のプロセスが、すでにいる
      {:error, {:already_started, _pid}} -> {:error, :already_open}
      {:error, reason} -> {:error, reason}
    end
  end

  def find(id) do
    case Registry.lookup(Rooms, id) do
      [{pid, _value}] -> {:ok, pid}
      [] -> {:error, :not_found}
    end
  end
end

{:ok, _pid} = Rooms.Door.open("昼食")
IO.inspect(elem(Rooms.Door.open("昼食"), 0))
IO.inspect(Rooms.Door.open("昼食"))
IO.inspect(elem(Rooms.Door.find("昼食"), 0))
IO.inspect(Rooms.Door.find("夕食"))
