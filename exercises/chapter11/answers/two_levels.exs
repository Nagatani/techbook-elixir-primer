Logger.configure(level: :none)

defmodule Broken do
  use Agent

  def start_link(_) do
    Agent.start_link(fn -> 0 end, name: __MODULE__)
  end
end

inner = %{
  id: :inner,
  type: :supervisor,
  start:
    {Supervisor, :start_link,
     [[Broken], [strategy: :one_for_one, max_restarts: 1, name: :inner]]}
}

{:ok, outer} =
  Supervisor.start_link([inner], strategy: :one_for_one, max_restarts: 3)

first = Process.whereis(:inner)

for n <- 1..2 do
  Process.exit(Process.whereis(Broken), :kill)
  Process.sleep(50)
  same? = Process.whereis(:inner) == first
  IO.puts("#{n}回目: 内側の監視役は同じか #{same?}")
end

IO.puts("外側の監視役は生きているか #{Process.alive?(outer)}")
