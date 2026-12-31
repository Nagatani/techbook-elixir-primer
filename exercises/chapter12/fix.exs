# 課題2: 起動できない理由を読み取り、1か所だけ直す

Logger.configure(level: :none)
Process.flag(:trap_exit, true)

defmodule Room do
  use GenServer, restart: :transient

  def start_link(id) do
    GenServer.start_link(__MODULE__, id, name: name(id))
  end

  def name(id), do: {:via, Registry, {Rooms, id}}

  @impl true
  def init(id), do: {:ok, id}
end

children = [
  {Room, "昼食"},
  {Registry, keys: :unique, name: Rooms}
]

case Supervisor.start_link(children, strategy: :rest_for_one) do
  {:ok, _sup} ->
    IO.inspect(Registry.count(Rooms), label: "台帳に載った数")

  {:error, reason} ->
    IO.inspect(reason, label: "起動できない")
end
