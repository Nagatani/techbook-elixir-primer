Logger.configure(level: :none)

defmodule Flaky do
  use GenServer

  def start_link(reporter) do
    GenServer.start_link(__MODULE__, reporter, name: __MODULE__)
  end

  def work(n), do: GenServer.cast(__MODULE__, {:work, n})

  @impl true
  def init(reporter) do
    send(reporter, :started)
    {:ok, reporter}
  end

  # 確率の代わりに、3で割り切れる仕事で必ず落とす
  @impl true
  def handle_cast({:work, n}, _reporter) when rem(n, 3) == 0 do
    raise "#{n}番の仕事に失敗"
  end

  def handle_cast({:work, n}, reporter) do
    send(reporter, {:done, n})
    {:noreply, reporter}
  end
end

defmodule Report do
  # 静かになるまで、届いた知らせを古い順に集める
  def collect(messages \\ []) do
    receive do
      message -> collect([message | messages])
    after
      100 -> Enum.reverse(messages)
    end
  end
end

{:ok, _sup} =
  Supervisor.start_link([{Flaky, self()}], strategy: :one_for_one)

for n <- 1..7 do
  Flaky.work(n)
  Process.sleep(20)
end

IO.inspect(Report.collect())
