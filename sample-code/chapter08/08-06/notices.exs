defmodule Notice do
  # 全体の流れはここで決め、本文は関数で受け取る
  def build(title, body), do: "[QuickPoll] " <> body.(title)

  def opened(title), do: "#{title}の受付を始めました"
  def closed(title), do: "#{title}は終了しました"
end

IO.puts(Notice.build("昼食", &Notice.opened/1))
IO.puts(Notice.build("昼食", &Notice.closed/1))
