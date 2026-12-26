defmodule PriceServer do
  # オブジェクトのつもりで、計算をGenServerに入れた例
  use GenServer

  def start_link, do: GenServer.start_link(__MODULE__, nil)
  def with_tax(pid, price), do: GenServer.call(pid, {:with_tax, price})

  @impl true
  def init(nil), do: {:ok, nil}

  @impl true
  def handle_call({:with_tax, price}, _from, state),
    do: {:reply, Price.with_tax(price), state}
end

defmodule Price do
  def with_tax(price) do
    # 時間のかかる計算の代わり
    Process.sleep(100)
    div(price * 110, 100)
  end
end

measure = fn label, work ->
  {time, _} =
    :timer.tc(fn ->
      1..10
      |> Enum.map(fn n -> Task.async(fn -> work.(n * 100) end) end)
      |> Task.await_many()
    end)

  IO.puts("#{label}: #{div(time, 1000)}ミリ秒")
end

{:ok, pid} = PriceServer.start_link()
measure.("GenServerに依頼", &PriceServer.with_tax(pid, &1))
measure.("関数を直接呼ぶ", &Price.with_tax/1)
