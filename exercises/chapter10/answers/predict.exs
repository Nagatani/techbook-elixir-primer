# 課題1: 実行する前に、README.md の表を埋める

defmodule Stock do
  use GenServer

  def start_link(count), do: GenServer.start_link(__MODULE__, count)

  @impl true
  def init(count), do: {:ok, count}

  @impl true
  def handle_call(:take, _from, 0), do: {:reply, {:error, :empty}, 0}
  def handle_call(:take, _from, n), do: {:reply, {:ok, n - 1}, n - 1}
  def handle_call(:peek, _from, n), do: {:reply, n, n}
end

{:ok, pid} = Stock.start_link(2)

for request <- [:take, :peek, :take, :take] do
  reply = GenServer.call(pid, request)
  IO.puts("#{inspect(request)} → #{inspect(reply)}")
end
