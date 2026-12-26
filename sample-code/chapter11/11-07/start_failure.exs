Logger.configure(level: :none)

# 起動に失敗したときに、このスクリプトまで終わるのを防ぐ
Process.flag(:trap_exit, true)

defmodule Settings do
  use GenServer

  def start_link(path), do: GenServer.start_link(__MODULE__, path)

  @impl true
  def init(path) do
    case File.read(path) do
      {:ok, text} -> {:ok, text}
      {:error, reason} -> {:stop, {:cannot_read, path, reason}}
    end
  end
end

children = [{Settings, "poll.conf"}]
result = Supervisor.start_link(children, strategy: :one_for_one)
IO.inspect(result)
