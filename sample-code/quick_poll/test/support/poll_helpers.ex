defmodule QuickPoll.PollHelpers do
  @moduledoc "投票を作り、テストの終わりにプロセスを片付ける。"
  import ExUnit.Callbacks

  def create_poll(title \\ "昼食", options \\ "カレー\n寿司") do
    {:ok, record} =
      QuickPoll.create(%{title: title, options_text: options})

    record.id
  end

  # データベースの貸し出しが終わる前に、投票のプロセスを止める
  def stop_polls_on_exit do
    on_exit(fn ->
      for {_, pid, _, _} <-
            DynamicSupervisor.which_children(QuickPoll.PollSupervisor) do
        DynamicSupervisor.terminate_child(QuickPoll.PollSupervisor, pid)
      end
    end)
  end
end
