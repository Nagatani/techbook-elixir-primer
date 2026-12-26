# 2段階目: 自分で書いたプロセスに、投票を載せる（9章）
Code.require_file("lib/poll.exs", __DIR__)

defmodule PollLoop do
  def start(poll), do: spawn(fn -> loop(poll) end)

  def vote(pid, voter, option), do: ask(pid, {:vote, voter, option})
  def results(pid), do: ask(pid, :results)

  # 返事を取り違えないように、依頼ごとに目印を付ける
  defp ask(pid, request) do
    ref = make_ref()
    send(pid, {self(), ref, request})

    receive do
      {^ref, reply} -> reply
    after
      1000 -> {:error, :timeout}
    end
  end

  defp loop(poll) do
    receive do
      {from, ref, request} ->
        {reply, poll} = handle(request, poll)
        send(from, {ref, reply})
        loop(poll)
    end
  end

  # 計算は Poll に任せ、ここでは返事と次の状態を決めるだけ
  defp handle({:vote, voter, option}, poll) do
    case Poll.vote(poll, voter, option) do
      {:ok, new_poll} -> {:ok, new_poll}
      error -> {error, poll}
    end
  end

  defp handle(:results, poll), do: {Poll.results(poll), poll}
end

{:ok, poll} = Poll.new("昼食", ["カレー", "寿司"])
pid = PollLoop.start(poll)

# 100人が、それぞれのプロセスから同時に投票する
1..100
|> Enum.map(fn n ->
  option = if rem(n, 4) == 0, do: "寿司", else: "カレー"
  Task.async(fn -> PollLoop.vote(pid, "user#{n}", option) end)
end)
|> Task.await_many()

IO.inspect(PollLoop.results(pid), label: "100人の投票")

# 相手が落ちると、理由がわからないまま待たされる
Process.exit(pid, :kill)
IO.inspect(PollLoop.results(pid), label: "落ちたあと")

# 足りないもの: 相手の異常に気づくしくみ、起動や停止の決まり
