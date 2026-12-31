defmodule Slow do
  use GenServer

  def start_link, do: GenServer.start_link(__MODULE__, 0)

  def work(pid) do
    # 本文の5秒と1秒を、10分の1に縮めて試す
    GenServer.call(pid, :work, 550)
    :ok
  catch
    :exit, {:timeout, _call} -> :timeout
  end

  @impl true
  def init(count), do: {:ok, count}

  @impl true
  def handle_call(:work, _from, count) do
    Process.sleep(100)
    {:reply, :ok, count + 1}
  end

  def handle_call(:count, _from, count), do: {:reply, count, count}
end

{:ok, pid} = Slow.start_link()

results =
  1..10
  |> Enum.map(fn _ -> Task.async(fn -> Slow.work(pid) end) end)
  |> Task.await_many()

IO.inspect(Enum.member?(results, :ok), label: "間に合った依頼がある")
IO.inspect(Enum.member?(results, :timeout), label: "時間切れがある")
IO.inspect(GenServer.call(pid, :count), label: "終わった仕事")
