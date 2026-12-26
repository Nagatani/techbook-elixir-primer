{:ok, _} = Application.ensure_all_started(:phoenix_pubsub)
children = [{Phoenix.PubSub, name: Demo}]
{:ok, _} = Supervisor.start_link(children, strategy: :one_for_one)

defmodule Screen do
  # 画面の代わりに、届いた知らせを親に伝えるプロセス
  def open(name, topic, parent) do
    spawn(fn ->
      :ok = Phoenix.PubSub.subscribe(Demo, topic)
      send(parent, {:ready, name})
      loop(name, parent)
    end)
  end

  defp loop(name, parent) do
    receive do
      {:votes, count} ->
        send(parent, "#{name}: #{count}票")
        loop(name, parent)
    end
  end
end

topics = [A: "poll:lunch", B: "poll:lunch", C: "poll:trip"]

screens =
  for {name, topic} <- topics do
    pid = Screen.open(name, topic, self())
    receive(do: ({:ready, ^name} -> pid))
  end

show = fn ->
  Process.sleep(50)
  {:messages, texts} = Process.info(self(), :messages)
  for text <- texts, do: receive(do: (^text -> text))
end

Phoenix.PubSub.broadcast(Demo, "poll:lunch", {:votes, 1})
IO.inspect(Enum.sort(show.()))

# 画面が落ちると、購読も消える。ほかの画面には影響しない
Process.exit(hd(screens), :kill)
Process.sleep(20)
Phoenix.PubSub.broadcast(Demo, "poll:lunch", {:votes, 2})
IO.inspect(show.())
