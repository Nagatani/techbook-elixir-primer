send(self(), {:log, "起動しました"})
send(self(), {:vote, "カレー"})
send(self(), {:vote, "寿司"})

receive do
  {:vote, option} -> IO.puts("最初の票: #{option}")
end

IO.inspect(Process.info(self(), :messages), label: "残ったメッセージ")

receive do
  {:close, reason} -> IO.puts("締切: #{reason}")
after
  100 -> IO.puts("100ミリ秒待っても、締切の知らせは来ない")
end
