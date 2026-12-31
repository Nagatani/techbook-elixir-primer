# 課題1: 実行する前に、表示される順番を紙に書く

defmodule Part do
  use GenServer

  def start_link(name), do: GenServer.start_link(__MODULE__, name)

  # 同じモジュールの子を並べるので、id を名前にして区別する
  def child_spec(name) do
    %{id: name, start: {__MODULE__, :start_link, [name]}}
  end

  @impl true
  def init(name) do
    # 終わるときに terminate/2 を呼んでもらう設定
    Process.flag(:trap_exit, true)
    IO.puts("起動: #{name}")
    {:ok, name}
  end

  @impl true
  def terminate(_reason, name), do: IO.puts("終了: #{name}")
end

children = [{Part, "台帳"}, {Part, "投票"}, {Part, "画面"}]
{:ok, sup} = Supervisor.start_link(children, strategy: :rest_for_one)
IO.puts("--- 全員が起動した")
Supervisor.stop(sup)
