defmodule Room do
  use Agent, restart: :transient

  def start_link(name), do: Agent.start_link(fn -> name end)
end

{:ok, sup} = DynamicSupervisor.start_link(name: RoomSupervisor)
count = fn -> DynamicSupervisor.count_children(sup).active end

pids =
  for name <- ["雑談", "質問", "連絡"] do
    {:ok, pid} = DynamicSupervisor.start_child(sup, {Room, name})
    pid
  end

IO.puts("増やしたあと: #{count.()}")

[first, second, _] = pids

# 正常に終わった子は、起動し直されない
Agent.stop(first)
IO.puts("1つ終えたあと: #{count.()}")

# 異常終了した子は、起動し直される
Process.exit(second, :kill)
Process.sleep(50)
IO.puts("1つ落ちたあと: #{count.()}")
