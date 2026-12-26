defmodule QuickPoll.PollSupervisor do
  @moduledoc """
  投票のプロセスを、必要になるたびに増やす。

  再起動の回数の上限を、ほかの投票と共有しないように、
  投票ごとに専用の監視役を挟む。
  """
  use DynamicSupervisor

  def start_link(_arg) do
    DynamicSupervisor.start_link(__MODULE__, nil, name: __MODULE__)
  end

  @impl true
  def init(nil), do: DynamicSupervisor.init(strategy: :one_for_one)

  def start_poll(id, server) do
    # 投票が正常に終わったら、専用の監視役も終わる
    children = [Supervisor.child_spec(server, significant: true)]
    opts = [strategy: :one_for_one, auto_shutdown: :any_significant]

    DynamicSupervisor.start_child(__MODULE__, %{
      id: id,
      type: :supervisor,
      restart: :temporary,
      start: {Supervisor, :start_link, [children, opts]}
    })
  end
end
