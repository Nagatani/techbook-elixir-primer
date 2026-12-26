# 5段階目: 投票ごとにプロセスを作り、名前で探す（12章）
Code.require_file("lib/poll.exs", __DIR__)
Logger.configure(level: :none)

defmodule PollServer do
  # :transient は、異常終了のときだけ再起動する
  use GenServer, restart: :transient

  def start_link({id, poll}) do
    GenServer.start_link(__MODULE__, poll, name: name(id))
  end

  # 文字列のidを名前にする。アトムは増えない
  defp name(id), do: {:via, Registry, {PollRegistry, id}}

  def vote(id, voter, option) do
    GenServer.call(name(id), {:vote, voter, option})
  end

  def results(id), do: GenServer.call(name(id), :results)
  def stop(id), do: GenServer.stop(name(id))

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

defmodule Polls do
  def open(id, title, options) do
    with {:ok, poll} <- Poll.new(title, options) do
      child = {PollServer, {id, poll}}
      DynamicSupervisor.start_child(PollSupervisor, child)
    end
  end

  def count do
    DynamicSupervisor.count_children(PollSupervisor).active
  end
end

# Registryを先に起動する。落ちたら、後ろの投票も作り直す
children = [
  {Registry, keys: :unique, name: PollRegistry},
  {DynamicSupervisor, name: PollSupervisor}
]

{:ok, _} = Supervisor.start_link(children, strategy: :rest_for_one)

{:ok, _} = Polls.open("lunch", "昼食", ["カレー", "寿司"])
{:ok, _} = Polls.open("trip", "旅行", ["海", "山"])
PollServer.vote("lunch", "花子", "カレー")
PollServer.vote("trip", "花子", "山")
IO.inspect(Polls.count(), label: "投票の数")

# 片方が落ちても、もう片方は影響を受けない
[{pid, _}] = Registry.lookup(PollRegistry, "lunch")
Process.exit(pid, :kill)
Process.sleep(50)
IO.inspect(PollServer.results("lunch"), label: "落ちた昼食")
IO.inspect(PollServer.results("trip"), label: "無事な旅行")

{:error, {:already_started, _}} =
  Polls.open("trip", "旅行", ["海", "山"])

# 正常に終えた投票は、再起動されない
PollServer.stop("trip")
IO.inspect(Polls.count(), label: "終えたあとの数")

# 足りないもの: 票を守る場所
