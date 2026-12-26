# 4段階目: 監視して、落ちたら再起動する（11章）
Code.require_file("lib/poll.exs", __DIR__)
Logger.configure(level: :none)

defmodule PollServer do
  use GenServer

  def start_link(poll) do
    GenServer.start_link(__MODULE__, poll, name: __MODULE__)
  end

  def vote(voter, option) do
    GenServer.call(__MODULE__, {:vote, voter, option})
  end

  def results, do: GenServer.call(__MODULE__, :results)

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
end

{:ok, poll} = Poll.new("昼食", ["カレー", "寿司"])
children = [{PollServer, poll}]
{:ok, _sup} = Supervisor.start_link(children, strategy: :one_for_one)

PollServer.vote("花子", "カレー")
IO.inspect(PollServer.results(), label: "落ちる前")

PollServer |> Process.whereis() |> Process.exit(:kill)
Process.sleep(50)

# 動き続けるが、票は失われる
IO.inspect(PollServer.results(), label: "再起動のあと")
IO.inspect(PollServer.vote("太郎", "寿司"), label: "投票できるか")

# 足りないもの: 票を守る場所、2つ以上の投票
