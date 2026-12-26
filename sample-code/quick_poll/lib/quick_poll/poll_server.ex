defmodule QuickPoll.PollServer do
  @moduledoc """
  投票1件を受け持つプロセス。

  票の正はデータベースにある。ここには、計算のための写しを持つ。
  しばらく使われなければ終わり、次に必要になったら読み直す。
  """
  use GenServer, restart: :transient

  alias QuickPoll.{Notifier, Poll, Store}

  @idle_ms :timer.minutes(5)

  def start_link(opts) do
    GenServer.start_link(__MODULE__, opts,
      name: Keyword.fetch!(opts, :name)
    )
  end

  def get(server), do: GenServer.call(server, :get)

  def vote(server, voter, option),
    do: GenServer.call(server, {:vote, voter, option})

  def close(server), do: GenServer.call(server, :close)

  @impl true
  def init(opts) do
    id = Keyword.fetch!(opts, :id)
    idle = Keyword.get(opts, :idle_ms, @idle_ms)

    # 調べるときに、どの投票のプロセスかがわかるようにする
    Process.set_label({:poll, id})

    case Store.load(id) do
      {:ok, poll} -> {:ok, %{id: id, poll: poll, idle: idle}, idle}
      # 無い投票は異常ではないので、エラーにせず起動をやめる
      {:error, :not_found} -> :ignore
    end
  end

  @impl true
  def handle_call(:get, _from, state),
    do: {:reply, state.poll, state, state.idle}

  def handle_call({:vote, voter, option}, _from, state) do
    case Poll.vote(state.poll, voter, option) do
      {:ok, poll} ->
        # 保存してから、写しを更新し、知らせる
        :ok = Store.save_vote(state.id, voter, option)
        {:reply, :ok, publish(state, poll), state.idle}

      {:error, reason} ->
        {:reply, {:error, reason}, state, state.idle}
    end
  end

  # 2回目の締切では、何もしない
  def handle_call(:close, _from, %{poll: %{status: :closed}} = state) do
    {:reply, :ok, state, state.idle}
  end

  def handle_call(:close, _from, state) do
    :ok = Store.save_closed(state.id)
    state = publish(state, Poll.close(state.poll))
    :ok = Notifier.notify_closed(state.id, state.poll)
    {:reply, :ok, state, state.idle}
  end

  @impl true
  def handle_info(:timeout, state), do: {:stop, :normal, state}

  defp publish(state, poll) do
    Phoenix.PubSub.broadcast!(
      QuickPoll.PubSub,
      QuickPoll.topic(state.id),
      {:poll_updated, poll}
    )

    %{state | poll: poll}
  end
end
