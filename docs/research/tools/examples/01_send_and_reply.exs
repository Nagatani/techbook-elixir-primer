Code.require_file("../lib/see.exs", __DIR__)

# 2つのプロセスが手紙をやり取りする
events =
  See.messages(fn ->
    parent = self()

    child =
      spawn(fn ->
        receive do
          {:double, from, n} -> send(from, {:result, n * 2})
        end
      end)

    send(child, {:double, parent, 21})

    receive do
      {:result, value} -> value
    end
  end)

See.print(events)
IO.puts("")
IO.puts(See.mermaid(events))
