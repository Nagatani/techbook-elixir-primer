size = fn pid ->
  Process.sleep(200)
  {:memory, bytes} = Process.info(pid, :memory)
  "#{div(bytes, 1024)}KB"
end

wait = fn value ->
  receive do
    :show -> IO.inspect(value)
  end
end

state = %{name: "QuickPoll", votes: Enum.to_list(1..100_000)}

# 無名関数が state を使うと、state 全体がコピーされる
whole = spawn(fn -> wait.(state.name) end)
IO.puts("state を渡す: #{size.(whole)}")

# 先に必要な値だけを取り出す
name = state.name
part = spawn(fn -> wait.(name) end)
IO.puts("name だけを渡す: #{size.(part)}")
