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

run.("try で囲んだ Task.async", fn ->
  try do
    Task.await(Task.async(fn -> raise "失敗" end))
  rescue
    _ -> IO.puts("ここには来ない")
  end
end)

run.("Task.Supervisor.async_nolink", fn ->
  {:ok, sup} = Task.Supervisor.start_link()
  task = Task.Supervisor.async_nolink(sup, fn -> raise "失敗" end)

  case Task.yield(task, 1000) do
    {:ok, value} -> IO.inspect(value)
    {:exit, _reason} -> IO.puts("失敗を値として受け取った")
    nil -> Task.shutdown(task)
  end
end)

defmodule Slow do
  use GenServer

  @impl true
  def init(_), do: {:ok, 0}

  @impl true
  def handle_call(:work, _from, count) do
    Process.sleep(300)
    {:reply, :ok, count + 1}
  end

  def handle_call(:count, _from, count), do: {:reply, count, count}
end

{:ok, pid} = GenServer.start_link(Slow, nil)

try do
  GenServer.call(pid, :work, 100)
catch
  :exit, {:timeout, _} -> IO.puts("時間切れ")
end

# 時間切れになっても、頼んだ仕事は取り消されない
IO.puts("終わった仕事: #{GenServer.call(pid, :count)}")
