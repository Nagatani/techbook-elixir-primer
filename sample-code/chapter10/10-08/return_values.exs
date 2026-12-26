Logger.configure(level: :none)

defmodule Desk do
  use GenServer

  def start, do: GenServer.start(__MODULE__, 0)

  @impl true
  def init(count), do: {:ok, count}

  # 正しい形。返事と、次の状態を、GenServerに伝える
  @impl true
  def handle_call(:good, _from, count), do: {:reply, :ok, count + 1}

  # 返事だけを返してしまった
  def handle_call(:only_reply, _from, _count), do: :ok

  # 「返事はしない」と伝えてしまった
  def handle_call(:no_reply, _from, count), do: {:noreply, count}
end

ask = fn request ->
  {:ok, pid} = Desk.start()

  try do
    GenServer.call(pid, request, 100)
  catch
    :exit, {reason, _call} -> {:caller_exit, reason}
  end
  |> IO.inspect(label: inspect(request))

  IO.puts("  サーバーは生きているか: #{Process.alive?(pid)}")
end

ask.(:good)
ask.(:only_reply)
ask.(:no_reply)
