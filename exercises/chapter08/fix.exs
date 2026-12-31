# 課題2: 約束と名前を見比べて、1か所だけ直す

defmodule Notifier do
  @callback notify(message :: String.t()) :: :ok
end

defmodule ScreenNotifier do
  @behaviour Notifier

  @impl true
  def notifi(message), do: IO.puts("画面: #{message}")
end

ScreenNotifier.notify("締め切りました")
