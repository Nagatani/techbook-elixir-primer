defmodule Prices do
  use GenServer

  @impl true
  def init(prices), do: {:ok, prices}

  @impl true
  def handle_call({:put, name, price}, _from, prices) do
    {:reply, :ok, Map.put(prices, name, price)}
  end

  # ほかのサービスに問い合わせるつもりの、遅い処理
  def fetch(_name) do
    Process.sleep(300)
    1200
  end
end

{:ok, pid} = GenServer.start_link(Prices, %{})

# 遅い処理は頼む側で済ませ、サーバーには結果だけを渡す
price = Prices.fetch("寿司")
:ok = GenServer.call(pid, {:put, "寿司", price}, 100)
IO.puts(price)
