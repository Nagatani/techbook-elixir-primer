defmodule Counter do
  use GenServer

  def start_link(count) do
    GenServer.start_link(__MODULE__, count, name: __MODULE__)
  end

  @impl true
  def init(count), do: {:ok, count}

  @impl true
  def handle_call(:value, _from, count), do: {:reply, count, count}
end

{:ok, _sup} =
  Supervisor.start_link([{Counter, 0}], strategy: :one_for_one)

IO.puts(GenServer.call(Counter, :value))
