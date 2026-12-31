# 課題1: 実行する前に、起動し直されるものを紙に書く

Logger.configure(level: :none)

defmodule Part do
  use Agent

  def start_link(name), do: Agent.start_link(fn -> 0 end, name: name)

  def child_spec(name) do
    %{id: name, start: {__MODULE__, :start_link, [name]}}
  end
end

names = [:db, :server, :screen]

for {strategy, target} <- [
      one_for_one: :db,
      rest_for_one: :server,
      one_for_all: :screen
    ] do
  children = Enum.map(names, &{Part, &1})
  {:ok, sup} = Supervisor.start_link(children, strategy: strategy)
  before = Map.new(names, &{&1, Process.whereis(&1)})

  Process.exit(before[target], :kill)
  Process.sleep(50)

  restarted = Enum.filter(names, &(Process.whereis(&1) != before[&1]))
  IO.puts("#{strategy}で#{target}が落ちた: #{inspect(restarted)}")
  Supervisor.stop(sup)
end
