defmodule Idle do
  # 自分から正常に終わったときは、起動し直さない
  use GenServer, restart: :transient

  def start_link(ms), do: GenServer.start_link(__MODULE__, ms)
  def touch(pid), do: GenServer.call(pid, :touch)

  # 戻り値の最後の数は、次のメッセージを待つ時間の上限
  @impl true
  def init(ms), do: {:ok, ms, ms}

  @impl true
  def handle_call(:touch, _from, ms), do: {:reply, :ok, ms, ms}

  # 待っている間に何も届かないと、:timeout が届く
  @impl true
  def handle_info(:timeout, ms), do: {:stop, :normal, ms}
end

{:ok, sup} = DynamicSupervisor.start_link(strategy: :one_for_one)
{:ok, pid} = DynamicSupervisor.start_child(sup, {Idle, 300})

# 使われている間は、終わらない
for _ <- 1..4 do
  Process.sleep(150)
  Idle.touch(pid)
end

IO.inspect(Process.alive?(pid), label: "使っている間")

Process.sleep(500)
IO.inspect(Process.alive?(pid), label: "放っておいたあと")

%{active: active} = DynamicSupervisor.count_children(sup)
IO.inspect(active, label: "残っている子の数")
