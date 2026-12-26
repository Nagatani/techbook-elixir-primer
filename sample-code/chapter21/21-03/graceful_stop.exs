defmodule Part do
  use GenServer

  def child_spec(name),
    do: %{id: name, start: {__MODULE__, :start_link, [name]}}

  def start_link(name), do: GenServer.start_link(__MODULE__, name)

  @impl true
  def init(name) do
    # 終わる前に、terminate/2 を呼んでもらう
    Process.flag(:trap_exit, true)
    IO.puts("開始: #{name}")
    {:ok, name}
  end

  @impl true
  def terminate(_reason, name), do: IO.puts("終了: #{name}")
end

children = [{Part, "データベース"}, {Part, "投票"}, {Part, "Web"}]
{:ok, sup} = Supervisor.start_link(children, strategy: :one_for_one)
Supervisor.stop(sup)
