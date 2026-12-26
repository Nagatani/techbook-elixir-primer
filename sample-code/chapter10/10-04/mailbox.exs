defmodule SlowLogger do
  use GenServer

  def start_link, do: GenServer.start_link(__MODULE__, 0)
  def log_cast(pid, text), do: GenServer.cast(pid, {:log, text})
  def log_call(pid, text), do: GenServer.call(pid, {:log, text})

  @impl true
  def init(count), do: {:ok, count}

  @impl true
  def handle_cast({:log, _text}, count) do
    # 1件に1ミリ秒かかる処理
    Process.sleep(1)
    {:noreply, count + 1}
  end

  @impl true
  def handle_call({:log, _text}, _from, count) do
    Process.sleep(1)
    {:reply, :ok, count + 1}
  end
end

report = fn label, pid, work ->
  {time, _} = :timer.tc(fn -> Enum.each(1..1000, work) end)
  info = Process.info(pid, [:message_queue_len, :memory])

  IO.puts("#{label}: 送る側の時間 #{div(time, 1000)}ミリ秒")
  IO.puts("  たまったメッセージ #{info[:message_queue_len]}通")
  IO.puts("  メモリ #{div(info[:memory], 1024)}KB")
end

{:ok, a} = SlowLogger.start_link()
report.("cast", a, fn n -> SlowLogger.log_cast(a, "message #{n}") end)

{:ok, b} = SlowLogger.start_link()
report.("call", b, fn n -> SlowLogger.log_call(b, "message #{n}") end)
