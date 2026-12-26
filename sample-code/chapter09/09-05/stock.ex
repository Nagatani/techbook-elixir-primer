defmodule Stock do
  def start(count), do: spawn(fn -> loop(count) end)

  def ask(pid, request) do
    ref = make_ref()
    send(pid, {self(), ref, request})

    receive do
      {^ref, reply} -> reply
    end
  end

  defp loop(count) do
    receive do
      {from, ref, request} ->
        {reply, count} = handle(request, count)
        send(from, {ref, reply})
        loop(count)
    end
  end

  defp handle(:left, count), do: {count, count}
  defp handle(:take, count), do: {:ok, count - 1}

  # 確認と更新を、1通で済ませる
  defp handle(:buy, count) when count > 0, do: {:ok, count - 1}
  defp handle(:buy, count), do: {:sold_out, count}
end
