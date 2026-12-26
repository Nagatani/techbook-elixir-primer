# 3段階目: GenServerに置き換える（10章）
Code.require_file("lib/poll.exs", __DIR__)

defmodule PollServer do
  use GenServer

  def start(poll), do: GenServer.start(__MODULE__, poll)

  def vote(pid, voter, option),
    do: GenServer.call(pid, {:vote, voter, option})

  def results(pid), do: GenServer.call(pid, :results)
  def close_after(pid, ms), do: GenServer.cast(pid, {:close_after, ms})

  @impl true
  def init(poll), do: {:ok, poll}

  @impl true
  def handle_call({:vote, voter, option}, _from, poll) do
    case Poll.vote(poll, voter, option) do
      {:ok, new_poll} -> {:reply, :ok, new_poll}
      error -> {:reply, error, poll}
    end
  end

  def handle_call(:results, _from, poll) do
    {:reply, Poll.results(poll), poll}
  end

  @impl true
  def handle_cast({:close_after, ms}, poll) do
    Process.send_after(self(), :close, ms)
    {:noreply, poll}
  end

  # 自分で予約した手紙が届いたら、締め切る
  @impl true
  def handle_info(:close, poll), do: {:noreply, Poll.close(poll)}
end

{:ok, poll} = Poll.new("昼食", ["カレー", "寿司"])
{:ok, pid} = PollServer.start(poll)

IO.inspect(PollServer.vote(pid, "花子", "カレー"), label: "投票")
PollServer.close_after(pid, 50)
Process.sleep(100)
IO.inspect(PollServer.vote(pid, "太郎", "寿司"), label: "締切後の投票")
IO.inspect(PollServer.results(pid), label: "結果")

# 相手がいなければ、待たずに理由がわかる
Process.exit(pid, :kill)
Process.sleep(10)

try do
  PollServer.results(pid)
catch
  :exit, {reason, _call} -> IO.inspect(reason, label: "落ちたあと")
end

# 足りないもの: 落ちたときに、誰が立て直すのか
