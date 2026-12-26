defmodule Helper do
  use Agent

  def start_link(name), do: Agent.start_link(fn -> 0 end, name: name)
  def start(name), do: Agent.start(fn -> 0 end, name: name)
end

defmodule Poll do
  use GenServer

  def start_link(_), do: GenServer.start_link(__MODULE__, nil)

  # 監視役を通さずに、別のプロセスを起動している
  @impl true
  def init(_), do: Helper.start(:orphan)
end

defmodule Tree do
  use Supervisor

  def start_link(_), do: Supervisor.start_link(__MODULE__, nil)

  @impl true
  def init(_) do
    Supervisor.init([{Helper, :child}], strategy: :one_for_one)
  end
end

left? = fn name -> Process.whereis(name) != nil end

{:ok, poll} = Poll.start_link(nil)
GenServer.stop(poll)
IO.inspect(left?.(:orphan), label: "サーバーが自分で起動した相手が残るか")

{:ok, tree} = Tree.start_link(nil)
Supervisor.stop(tree)
IO.inspect(left?.(:child), label: "監視役の子が残るか")
