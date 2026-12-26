defmodule MiniServer do
  # どんなサーバーにも共通する部分
  def start(module, arg) do
    spawn(fn -> loop(module, module.init(arg)) end)
  end

  def call(pid, request) do
    ref = make_ref()
    send(pid, {self(), ref, request})

    receive do
      {^ref, reply} -> reply
    end
  end

  defp loop(module, state) do
    receive do
      {from, ref, request} ->
        {reply, new_state} = module.handle_call(request, state)
        send(from, {ref, reply})
        loop(module, new_state)
    end
  end
end

defmodule Counter do
  # カウンターだけに必要な部分
  def init(count), do: count

  def handle_call({:add, n}, count), do: {:ok, count + n}
  def handle_call(:value, count), do: {count, count}
end

pid = MiniServer.start(Counter, 0)
MiniServer.call(pid, {:add, 2})
MiniServer.call(pid, {:add, 3})
IO.puts("合計: #{MiniServer.call(pid, :value)}")
