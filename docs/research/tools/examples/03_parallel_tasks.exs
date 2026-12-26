Code.require_file("../lib/see.exs", __DIR__)

# 3つのTaskが同時に動く。返事が届く順は、頼んだ順とは限らない
events =
  See.messages(fn ->
    [30, 10, 20]
    |> Enum.map(fn ms ->
      Task.async(fn ->
        Process.sleep(ms)
        ms
      end)
    end)
    |> Task.await_many()
  end)

See.print(events)
IO.puts("")
IO.puts(See.mermaid(events))
