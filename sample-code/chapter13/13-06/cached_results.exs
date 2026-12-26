Code.require_file("poll.ex", __DIR__)
Code.require_file("result_cache.ex", __DIR__)

defmodule PollServer do
  use GenServer

  def start_link({id, poll}) do
    GenServer.start_link(__MODULE__, {id, poll}, name: __MODULE__)
  end

  def vote(voter, option) do
    GenServer.call(__MODULE__, {:vote, voter, option})
  end

  # 結果は、サーバーに頼まずに表から読む
  def results(id), do: ResultCache.get(id)

  @impl true
  def init({id, poll}), do: {:ok, publish(id, poll)}

  @impl true
  def handle_call({:vote, voter, option}, _from, {id, poll}) do
    case Poll.vote(poll, voter, option) do
      {:ok, new_poll} -> {:reply, :ok, publish(id, new_poll)}
      error -> {:reply, error, {id, poll}}
    end
  end

  defp publish(id, poll) do
    ResultCache.put(id, Poll.results(poll))
    {id, poll}
  end
end

{:ok, poll} = Poll.new("昼食", ["カレー", "寿司"])
children = [ResultCache, {PollServer, {"lunch", poll}}]
{:ok, _} = Supervisor.start_link(children, strategy: :rest_for_one)

PollServer.vote("花子", "寿司")
IO.inspect(PollServer.results("lunch"), label: "表から読む")

# サーバーが手を離せなくても、結果は読める
:sys.suspend(PollServer)
IO.inspect(PollServer.results("lunch"), label: "停止中でも読める")
