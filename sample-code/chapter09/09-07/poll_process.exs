# 第7章で作ったPollモジュールを、変えずに読み込む
Code.require_file("poll.ex", __DIR__)

defmodule PollProcess do
  def start(poll), do: spawn(fn -> loop(poll) end)

  def vote(pid, voter, option), do: ask(pid, {:vote, voter, option})
  def results(pid), do: ask(pid, :results)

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

  # 決まりは Poll に任せ、返事と次の状態だけを決める
  defp handle({:vote, voter, option}, poll) do
    case Poll.vote(poll, voter, option) do
      {:ok, new_poll} -> {:ok, new_poll}
      {:error, reason} -> {{:error, reason}, poll}
    end
  end

  defp handle(:results, poll), do: {Poll.results(poll), poll}
end

{:ok, poll} = Poll.new("昼食", ["カレー", "寿司"])
pid = PollProcess.start(poll)

IO.inspect(PollProcess.vote(pid, "花子", "カレー"), label: "花子")
IO.inspect(PollProcess.vote(pid, "太郎", "ラーメン"), label: "太郎")
IO.inspect(PollProcess.results(pid), label: "結果")

Process.exit(pid, :kill)
IO.inspect(PollProcess.results(pid), label: "落ちたあと")
