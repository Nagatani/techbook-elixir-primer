defmodule Memory do
  # 関数を渡してプロセスを作り、使っているメモリを調べる
  def of(fun) do
    pid = spawn(fun)
    Process.sleep(50)
    {:memory, bytes} = Process.info(pid, :memory)
    Process.exit(pid, :kill)
    "#{div(bytes, 1024)}KB"
  end

  def hold(value) do
    Process.sleep(:infinity)
    value
  end
end

poll = %{title: "昼食", voters: Enum.to_list(1..100_000)}

IO.puts("pollを使う: #{Memory.of(fn -> Memory.hold(poll.title) end)}")

title = poll.title
IO.puts("titleを使う: #{Memory.of(fn -> Memory.hold(title) end)}")
