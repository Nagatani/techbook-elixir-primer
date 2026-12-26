Logger.configure(level: :none)

# 別のプロセスで動かし、最後まで進めたかを確かめる
run = fn label, work ->
  {pid, ref} = spawn_monitor(work)

  receive do
    {:DOWN, ^ref, :process, ^pid, :normal} ->
      IO.puts("#{label}: 最後まで動いた")

    {:DOWN, ^ref, :process, ^pid, _reason} ->
      IO.puts("#{label}: 途中で落ちた")
  end
end

run.("Task.async", fn ->
  try do
    Task.await(Task.async(fn -> raise "失敗" end))
  rescue
    _ -> IO.puts("ここには来ない")
  end
end)

run.("async_nolink", fn ->
  {:ok, sup} = Task.Supervisor.start_link()
  task = Task.Supervisor.async_nolink(sup, fn -> raise "失敗" end)

  case Task.yield(task, 1000) || Task.shutdown(task) do
    {:ok, value} -> IO.inspect(value)
    {:exit, _reason} -> IO.puts("失敗を、値として受け取った")
    nil -> IO.puts("時間内に終わらなかった")
  end
end)
