Logger.configure(level: :none)

defmodule Part do
  use Agent

  def start_link(name), do: Agent.start_link(fn -> 0 end, name: name)

  def child_spec(name) do
    %{id: name, start: {__MODULE__, :start_link, [name]}}
  end
end

names = [:first, :second, :third]

for strategy <- [:one_for_one, :one_for_all, :rest_for_one] do
  children = Enum.map(names, &{Part, &1})
  {:ok, sup} = Supervisor.start_link(children, strategy: strategy)

  before = Map.new(names, &{&1, Process.whereis(&1)})
  Process.exit(before.second, :kill)
  Process.sleep(50)

  # pidの変わったものが、起動し直されたプロセス
  restarted = Enum.filter(names, &(Process.whereis(&1) != before[&1]))
  IO.puts("#{strategy}: #{inspect(restarted)}")
  Supervisor.stop(sup)
end
