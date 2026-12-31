# 課題3: 届いた知らせを自分宛てのメッセージにする MemoryNotifier を足す

defmodule Notifier do
  @callback notify(message :: String.t()) :: :ok
end

defmodule ScreenNotifier do
  @behaviour Notifier

  @impl true
  def notify(message), do: IO.puts("画面: #{message}")
end

defmodule Closing do
  # 知らせ方は、引数で受け取る
  def close(title, notifier \\ ScreenNotifier) do
    notifier.notify("#{title}を締め切りました")
  end
end

Closing.close("昼食")
# 書けたら、次の2行の先頭の # を消す
# Closing.close("夕食", MemoryNotifier)
# IO.inspect(MemoryNotifier.all())
