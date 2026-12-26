defmodule Reminder do
  use GenServer

  def start_link(ms), do: GenServer.start_link(__MODULE__, ms)
  def rest(pid), do: GenServer.cast(pid, :rest)

  @impl true
  def init(ms) do
    schedule(ms)
    {:ok, %{ms: ms, count: 0, resting: false}}
  end

  # 返事をしない依頼
  @impl true
  def handle_cast(:rest, state), do: {:noreply, %{state | resting: true}}

  # GenServerの関数を通さずに届いたメッセージ
  @impl true
  def handle_info(:tick, %{resting: true} = state) do
    IO.puts("休憩中なので、もう知らせない")
    {:noreply, state}
  end

  def handle_info(:tick, state) do
    IO.puts("#{state.count + 1}回目の知らせ")
    schedule(state.ms)
    {:noreply, %{state | count: state.count + 1}}
  end

  defp schedule(ms), do: Process.send_after(self(), :tick, ms)
end

{:ok, pid} = Reminder.start_link(100)
Process.sleep(250)
Reminder.rest(pid)
Process.sleep(100)
