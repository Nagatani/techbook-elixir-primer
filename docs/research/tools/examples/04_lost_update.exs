Code.require_file("../lib/see.exs", __DIR__)

# 読み取りと書き込みを分けると、間に割り込まれて更新が失われる
{:ok, counter} = Agent.start_link(fn -> 0 end)

events =
  See.messages(
    fn ->
      for _ <- 1..2 do
        Task.async(fn ->
          n = Agent.get(counter, & &1)
          Process.sleep(10)
          Agent.update(counter, fn _ -> n + 1 end)
        end)
      end
      |> Task.await_many()
    end,
    also: [counter: counter]
  )

See.print(events)
IO.puts("2回足した結果: #{Agent.get(counter, & &1)}")
