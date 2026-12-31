defmodule Prices do
  use GenServer

  @impl true
  def init(prices), do: {:ok, prices}

  @impl true
  def handle_call({:load, name}, _from, prices) do
    price = fetch(name)
    {:reply, price, Map.put(prices, name, price)}
  end

  # ほかのサービスに問い合わせるつもりの、遅い処理
  def fetch(_name) do
    Process.sleep(300)
    1200
  end
end

{:ok, pid} = GenServer.start_link(Prices, %{})
IO.puts(GenServer.call(pid, {:load, "寿司"}, 100))
