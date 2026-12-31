Logger.configure(level: :none)

# 一緒に終わる代わりに、知らせとして受け取る設定
Process.flag(:trap_exit, true)

pid = spawn_link(fn -> exit(:broken) end)

receive do
  {:EXIT, ^pid, reason} ->
    IO.puts("知らせが届いた: #{inspect(reason)}")
end

IO.puts("自分は、まだ動いている")
