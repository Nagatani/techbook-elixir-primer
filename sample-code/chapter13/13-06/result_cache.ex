defmodule ResultCache do
  # 表の持ち主。複雑な仕事をしないので、落ちにくい
  use GenServer

  def start_link(_), do: GenServer.start_link(__MODULE__, nil)
  def put(id, results), do: :ets.insert(__MODULE__, {id, results})

  def get(id) do
    case :ets.lookup(__MODULE__, id) do
      [{^id, results}] -> {:ok, results}
      [] -> {:error, :not_found}
    end
  end

  @impl true
  def init(_) do
    opts = [:named_table, :public, read_concurrency: true]
    {:ok, :ets.new(__MODULE__, opts)}
  end
end
