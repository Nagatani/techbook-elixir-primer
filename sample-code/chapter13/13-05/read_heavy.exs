defmodule Holder do
  use GenServer

  def start_link(results), do: GenServer.start_link(__MODULE__, results)
  def read(pid), do: GenServer.call(pid, :read, :infinity)

  @impl true
  def init(results), do: {:ok, results}

  @impl true
  def handle_call(:read, _from, results), do: {:reply, results, results}
end

results = for n <- 1..20, do: {"選択肢#{n}", n}
{:ok, pid} = Holder.start_link(results)
:ets.new(:results, [:named_table, read_concurrency: true])
:ets.insert(:results, {:lunch, results})

# 200人が、それぞれ5000回ずつ読む
measure = fn label, read ->
  {time, _} =
    :timer.tc(fn ->
      1..200
      |> Enum.map(fn _ ->
        Task.async(fn -> Enum.each(1..5000, fn _ -> read.() end) end)
      end)
      |> Task.await_many(:infinity)
    end)

  IO.puts("#{label}: #{div(time, 1000)}ミリ秒")
end

measure.("GenServerから読む", fn -> Holder.read(pid) end)
measure.("ETSから読む", fn -> :ets.lookup(:results, :lunch) end)
