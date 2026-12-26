defmodule QuickPoll.Notifier do
  @moduledoc """
  締め切った結果を、外へ知らせる約束。

  設定の`config :quick_poll, :notifier, {モジュール, 引数}`で実装を選ぶ。
  """

  @callback closed(id :: String.t(), QuickPoll.Poll.t(), arg :: term()) ::
              :ok | {:error, term()}

  @doc """
  投票のプロセスを待たせないように、別のプロセスで知らせる。

  届くことは保証しない。知らせる前にVMが止まれば、失われる。
  """
  def notify_closed(id, poll) do
    case Application.get_env(:quick_poll, :notifier) do
      nil ->
        :ok

      {module, arg} ->
        {:ok, _pid} =
          Task.Supervisor.start_child(
            QuickPoll.TaskSupervisor,
            module,
            :closed,
            [id, poll, arg]
          )

        :ok
    end
  end
end
