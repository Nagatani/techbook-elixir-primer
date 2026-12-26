defmodule Mail do
  # 同時に送っている数を数えながら、1通送る
  def send_to(user, counter) do
    now =
      Agent.get_and_update(counter, fn {now, max} ->
        {now + 1, {now + 1, max(now + 1, max)}}
      end)

    Process.sleep(20)
    Agent.update(counter, fn {now, max} -> {now - 1, max} end)
    {user, now}
  end
end

for limit <- [5, 50] do
  {:ok, counter} = Agent.start_link(fn -> {0, 0} end)

  {time, sent} =
    :timer.tc(fn ->
      1..100
      |> Task.async_stream(&Mail.send_to(&1, counter),
        max_concurrency: limit
      )
      |> Enum.count(&match?({:ok, _}, &1))
    end)

  {_, max} = Agent.get(counter, & &1)
  IO.puts("上限#{limit}: #{sent}通を#{div(time, 1000)}ミリ秒で送信")
  IO.puts("  同時に動いた最大の数 #{max}")
end
