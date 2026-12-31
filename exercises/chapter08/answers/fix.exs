defmodule Notifier do
  @callback notify(message :: String.t()) :: :ok
end

defmodule ScreenNotifier do
  @behaviour Notifier

  @impl true
  def notify(message), do: IO.puts("画面: #{message}")
end

ScreenNotifier.notify("締め切りました")
