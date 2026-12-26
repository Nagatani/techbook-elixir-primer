Logger.configure(level: :none)

defmodule Broken do
  use GenServer

  def start_link(_), do: GenServer.start_link(__MODULE__, nil)

  # 起動はできるが、すぐに落ちる
  @impl true
  def init(_) do
    send(:reporter, :started)
    {:ok, nil, {:continue, :work}}
  end

  @impl true
  def handle_continue(:work, _state), do: raise("設定が間違っている")
end

defmodule Count do
  # 静かになるまで、起動の知らせを数える
  def started(count \\ 0) do
    receive do
      :started -> started(count + 1)
    after
      200 -> count
    end
  end
end

Process.register(self(), :reporter)

# スーパーバイザーが終わったことを、知らせとして受け取る
Process.flag(:trap_exit, true)

{:ok, sup} =
  Supervisor.start_link([Broken],
    strategy: :one_for_one,
    max_restarts: 3
  )

receive do
  {:EXIT, ^sup, reason} -> IO.inspect(reason, label: "監視役も終わった")
end

IO.puts("起動した回数: #{Count.started()}")
