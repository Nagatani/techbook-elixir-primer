defmodule Ticker do
  use GenServer

  def start_link(ms), do: GenServer.start_link(__MODULE__, ms)

  @impl true
  def init(ms) do
    schedule(ms)
    {:ok, %{ms: ms, count: 0}}
  end

  @impl true
  def handle_info(:tick, state) do
    count = state.count + 1
    IO.puts("#{count}回目")
    # 次の予約をしないと、1回で終わる
    schedule(state.ms)
    {:noreply, %{state | count: count}}
  end

  defp schedule(ms), do: Process.send_after(self(), :tick, ms)
end

{:ok, _pid} = Ticker.start_link(200)
Process.sleep(700)
