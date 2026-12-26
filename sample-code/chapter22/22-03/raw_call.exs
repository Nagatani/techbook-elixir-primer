defmodule Counter do
  use GenServer

  @impl true
  def init(count), do: {:ok, count}

  @impl true
  def handle_call({:add, n}, _from, count) do
    {:reply, count + n, count + n}
  end
end

# Elixirの窓口と、その下にあるErlangの窓口
{:ok, pid} = :gen_server.start_link(Counter, 0, [])
IO.inspect(GenServer.call(pid, {:add, 1}), label: "GenServer.call")
IO.inspect(:gen_server.call(pid, {:add, 1}), label: ":gen_server.call")

# さらにその下では、決まった形のメッセージが行き来している
ref = make_ref()
send(pid, {:"$gen_call", {self(), ref}, {:add, 1}})

receive do
  {^ref, reply} -> IO.inspect(reply, label: "sendとreceive")
end
