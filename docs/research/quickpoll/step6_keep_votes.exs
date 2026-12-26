# 6段階目: 落ちても票を失わないようにする（11、13章）
Code.require_file("lib/poll.exs", __DIR__)
Logger.configure(level: :none)

defmodule VoteStore do
  # 表の持ち主。複雑な仕事をしないので、落ちにくい
  use GenServer
  def start_link(_), do: GenServer.start_link(__MODULE__, nil)

  @impl true
  def init(_) do
    :ets.new(__MODULE__, [:set, :public, :named_table])
    {:ok, nil}
  end

  def save(id, poll), do: :ets.insert(__MODULE__, {id, poll})

  def load(id) do
    case :ets.lookup(__MODULE__, id) do
      [{^id, poll}] -> {:ok, poll}
      [] -> :error
    end
  end
end

defmodule PollServer do
  use GenServer

  def start_link({id, _poll} = arg) do
    GenServer.start_link(__MODULE__, arg, name: id)
  end

  def vote(id, voter, option) do
    GenServer.call(id, {:vote, voter, option})
  end

  def results(id), do: GenServer.call(id, :results)

  # 保存した値があれば、そこから始める
  @impl true
  def init({id, new_poll}) do
    case VoteStore.load(id) do
      {:ok, poll} -> {:ok, {id, poll}}
      :error -> {:ok, {id, new_poll}}
    end
  end

  @impl true
  def handle_call({:vote, voter, option}, _from, {id, poll}) do
    case Poll.vote(poll, voter, option) do
      {:ok, new_poll} ->
        # 保存してから「受け付けた」と返事をする
        VoteStore.save(id, new_poll)
        {:reply, :ok, {id, new_poll}}

      error ->
        {:reply, error, {id, poll}}
    end
  end

  def handle_call(:results, _from, {id, poll}) do
    {:reply, Poll.results(poll), {id, poll}}
  end
end

{:ok, poll} = Poll.new("昼食", ["カレー", "寿司"])

# 表の持ち主を先に起動する
children = [VoteStore, {PollServer, {:lunch, poll}}]
{:ok, _} = Supervisor.start_link(children, strategy: :rest_for_one)

PollServer.vote(:lunch, "花子", "カレー")
Process.exit(Process.whereis(:lunch), :kill)
Process.sleep(50)
IO.inspect(PollServer.results(:lunch), label: "再起動のあと")

# 足りないもの: 持ち主やVMが落ちると、表も消える。
# 本当に失えない票は、データベースに置く（18章）
