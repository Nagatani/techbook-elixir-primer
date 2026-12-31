# 課題1: 実行する前に、3行の結果を紙に書く

send(self(), {:vote, "カレー"})
send(self(), {:close, "正午"})
send(self(), {:vote, "寿司"})

receive do
  {:close, time} -> IO.puts("ア: #{time}")
end

receive do
  {:vote, option} -> IO.puts("イ: #{option}")
end

{:messages, rest} = Process.info(self(), :messages)
IO.puts("ウ: #{length(rest)}")
