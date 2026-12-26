defmodule PollFlow do
  @behaviour :gen_statem

  def start_link(ms), do: :gen_statem.start_link(__MODULE__, ms, [])
  def publish(pid), do: :gen_statem.call(pid, :publish)
  def vote(pid, option), do: :gen_statem.call(pid, {:vote, option})

  # 状態の名前と同じ名前の関数を呼んでもらう
  @impl true
  def callback_mode, do: :state_functions

  # はじめの状態は :draft。データは、状態とは別に持つ
  @impl true
  def init(ms), do: {:ok, :draft, %{ms: ms, votes: []}}

  # 準備中
  def draft({:call, from}, :publish, data) do
    actions = [{:reply, from, :ok}, {:state_timeout, data.ms, :close}]
    {:next_state, :open, data, actions}
  end

  def draft({:call, from}, {:vote, _option}, _data) do
    {:keep_state_and_data, {:reply, from, {:error, :not_open}}}
  end

  # 受付中
  def open({:call, from}, {:vote, option}, data) do
    data = %{data | votes: [option | data.votes]}
    {:keep_state, data, {:reply, from, :ok}}
  end

  def open({:call, from}, :publish, _data) do
    {:keep_state_and_data, {:reply, from, {:error, :already_open}}}
  end

  def open(:state_timeout, :close, data),
    do: {:next_state, :closed, data}

  # 締め切り後は、何を頼まれても断る
  def closed({:call, from}, _request, _data) do
    {:keep_state_and_data, {:reply, from, {:error, :closed}}}
  end
end

{:ok, pid} = PollFlow.start_link(100)
IO.inspect(PollFlow.vote(pid, "寿司"), label: "準備中の投票")
IO.inspect(PollFlow.publish(pid), label: "公開")
IO.inspect(PollFlow.vote(pid, "寿司"), label: "受付中の投票")
Process.sleep(150)
IO.inspect(PollFlow.vote(pid, "カレー"), label: "締め切り後の投票")
IO.inspect(:sys.get_state(pid), label: "状態とデータ")
