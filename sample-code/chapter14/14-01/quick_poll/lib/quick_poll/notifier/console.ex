defmodule QuickPoll.Notifier.Console do
  @moduledoc "結果を画面に出す実装。"
  @behaviour QuickPoll.Notifier

  @impl true
  def closed(poll, _arg) do
    IO.puts("締切: #{poll.title} #{inspect(QuickPoll.Poll.results(poll))}")
  end
end
