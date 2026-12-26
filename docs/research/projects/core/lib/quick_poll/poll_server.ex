defmodule QuickPoll.PollServer do
  @moduledoc "投票1件を受け持つプロセス。決まりは QuickPoll.Poll に任せる。"
  use GenServer, restart: :transient

  alias QuickPoll.Poll

  def start_link(opts) do
    {name, opts} = Keyword.pop(opts, :name)
    server_opts = if name, do: [name: name], else: []
    GenServer.start_link(__MODULE__, opts, server_opts)
  end

  def vote(server, voter, option) do
    GenServer.call(server, {:vote, voter, option})
  end

  def results(server), do: GenServer.call(server, :results)
  def close(server), do: GenServer.call(server, :close)

  @impl true
  def init(opts) do
    if ms = opts[:close_after],
      do: Process.send_after(self(), :close, ms)

    notifier = opts[:notifier] || {QuickPoll.Notifier.Console, nil}
    {:ok, %{poll: Keyword.fetch!(opts, :poll), notifier: notifier}}
  end

  @impl true
  def handle_call({:vote, voter, option}, _from, state) do
    case Poll.vote(state.poll, voter, option) do
      {:ok, poll} -> {:reply, :ok, %{state | poll: poll}}
      {:error, reason} -> {:reply, {:error, reason}, state}
    end
  end

  def handle_call(:results, _from, state) do
    {:reply, Poll.results(state.poll), state}
  end

  def handle_call(:close, _from, state) do
    {:reply, :ok, close_poll(state)}
  end

  @impl true
  def handle_info(:close, state), do: {:noreply, close_poll(state)}

  # 2回目の締切では、何もしない
  defp close_poll(%{poll: %{status: :closed}} = state), do: state

  defp close_poll(state) do
    poll = Poll.close(state.poll)
    {module, arg} = state.notifier
    module.closed(poll, arg)
    %{state | poll: poll}
  end
end
