Code.require_file("../lib/see.exs", __DIR__)
Logger.configure(level: :none)

# リンクした相手の異常終了に巻き込まれる
linked =
  See.messages(fn ->
    spawn_link(fn -> exit(:boom) end)
    Process.sleep(:infinity)
  end)

IO.puts("リンクした場合")
See.print(linked)

# モニターなら、終了の知らせを手紙で受け取るだけ
monitored =
  See.messages(fn ->
    {_pid, ref} = spawn_monitor(fn -> exit(:boom) end)

    receive do
      {:DOWN, ^ref, _, _, _reason} -> :ok
    end
  end)

IO.puts("\nモニターした場合")
See.print(monitored)
