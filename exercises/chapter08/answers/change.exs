defmodule Notifier do
  @callback notify(message :: String.t()) :: :ok
end

defmodule ScreenNotifier do
  @behaviour Notifier

  @impl true
  def notify(message), do: IO.puts("画面: #{message}")
end

defmodule MemoryNotifier do
  @behaviour Notifier

  # このプロセスだけが使える入れ物に、新しい順にためる
  @impl true
  def notify(message) do
    Process.put(:messages, [message | all()])
    :ok
  end

  def all, do: Process.get(:messages, [])
end

defmodule Closing do
  def close(title, notifier \\ ScreenNotifier) do
    notifier.notify("#{title}を締め切りました")
  end
end

Closing.close("昼食")
Closing.close("夕食", MemoryNotifier)
IO.inspect(MemoryNotifier.all())
