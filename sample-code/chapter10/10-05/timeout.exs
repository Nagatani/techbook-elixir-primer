defmodule Kitchen do
  use GenServer

  def start_link, do: GenServer.start_link(__MODULE__, 0)
  def count(pid), do: GenServer.call(pid, :count)

  def cook(pid) do
    # 100ミリ秒だけ待つ。省略すると5秒
    GenServer.call(pid, :cook, 100)
  catch
    :exit, {:timeout, _call} -> {:error, :timeout}
  end

  @impl true
  def init(count), do: {:ok, count}

  @impl true
  def handle_call(:cook, _from, count) do
    # 300ミリ秒かかる仕事
    Process.sleep(300)
    {:reply, :ok, count + 1}
  end

  def handle_call(:count, _from, count), do: {:reply, count, count}
end

{:ok, pid} = Kitchen.start_link()
IO.inspect(Kitchen.cook(pid), label: "注文")
IO.inspect(Kitchen.count(pid), label: "できた料理")
