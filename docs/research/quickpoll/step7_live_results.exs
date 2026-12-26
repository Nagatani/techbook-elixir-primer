# 7段階目: 票が入るたびに、見ている人へ知らせる（12、19章）
Code.require_file("lib/poll.exs", __DIR__)

defmodule PollServer do
  use GenServer

  def start_link(poll), do: GenServer.start_link(__MODULE__, poll)

  def vote(pid, voter, option),
    do: GenServer.call(pid, {:vote, voter, option})

  # 同じ話題を、何人でも購読できる
  def subscribe(topic), do: Registry.register(PollEvents, topic, nil)

  @impl true
  def init(poll), do: {:ok, poll}

  @impl true
  def handle_call({:vote, voter, option}, _from, poll) do
    case Poll.vote(poll, voter, option) do
      {:ok, new_poll} ->
        broadcast(new_poll)
        {:reply, :ok, new_poll}

      error ->
        {:reply, error, poll}
    end
  end

  defp broadcast(poll) do
    message = {:results, Poll.results(poll)}

    Registry.dispatch(PollEvents, poll.title, fn entries ->
      for {pid, _} <- entries, do: send(pid, message)
    end)
  end
end

defmodule Screen do
  # 画面の代わりに、受け取った結果を親へ知らせるプロセス
  def open(name, topic, parent) do
    spawn(fn ->
      {:ok, _} = PollServer.subscribe(topic)
      send(parent, {:ready, name})
      loop(name, parent)
    end)
  end

  defp loop(name, parent) do
    receive do
      {:results, results} ->
        send(parent, {:shown, name, results})
        loop(name, parent)

      :close ->
        :ok
    end
  end
end

{:ok, _} = Registry.start_link(keys: :duplicate, name: PollEvents)
{:ok, poll} = Poll.new("昼食", ["カレー", "寿司"])
{:ok, pid} = PollServer.start_link(poll)

show = fn name ->
  receive do
    {:shown, ^name, results} -> IO.puts("#{name}: #{inspect(results)}")
  after
    100 -> IO.puts("#{name}: 知らせは来ない")
  end
end

screen_a = Screen.open("画面A", "昼食", self())
_screen_b = Screen.open("画面B", "昼食", self())

for name <- ["画面A", "画面B"] do
  receive do
    {:ready, ^name} -> :ok
  end
end

PollServer.vote(pid, "花子", "寿司")
show.("画面A")
show.("画面B")

# 画面を閉じると、購読も自動で消える
ref = Process.monitor(screen_a)
send(screen_a, :close)

receive do
  {:DOWN, ^ref, _, _, _} -> Process.sleep(20)
end

PollServer.vote(pid, "太郎", "カレー")
show.("画面A")
show.("画面B")

# この形が、PhoenixのPubSubとLiveViewにつながる
