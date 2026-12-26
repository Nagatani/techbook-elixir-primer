defmodule Counter do
  use Agent

  def start_link(_arg) do
    Agent.start_link(fn -> 0 end, name: __MODULE__)
  end

  def increment do
    Agent.get_and_update(__MODULE__, fn n -> {n + 1, n + 1} end)
  end
end

{:ok, _supervisor} =
  Supervisor.start_link([Counter], strategy: :one_for_one)

IO.puts("1回目: #{Counter.increment()}")
IO.puts("2回目: #{Counter.increment()}")

# カウンターのプロセスを強制的に終了させる
old_pid = Process.whereis(Counter)
Process.exit(old_pid, :kill)
Process.sleep(100)

new_pid = Process.whereis(Counter)
IO.puts("別のプロセスに置き換わった: #{old_pid != new_pid}")
IO.puts("再起動後: #{Counter.increment()}")
