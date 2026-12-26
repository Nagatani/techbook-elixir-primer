defmodule Part do
  use GenServer

  def start_link(name), do: GenServer.start_link(__MODULE__, name)

  def child_spec(name) do
    %{id: name, start: {__MODULE__, :start_link, [name]}}
  end

  @impl true
  def init(name) do
    # 終了の合図を受け取り、terminate/2 で片付ける
    Process.flag(:trap_exit, true)
    IO.puts("起動: #{name}")
    {:ok, name}
  end

  @impl true
  def terminate(reason, name) do
    IO.puts("終了: #{name}（#{inspect(reason)}）")
  end
end

children = [{Part, "データベース"}, {Part, "投票"}, {Part, "Webの入り口"}]
{:ok, sup} = Supervisor.start_link(children, strategy: :one_for_one)
Supervisor.stop(sup)
