Code.require_file(
  "../../../sample-code/chapter20/cluster.exs",
  __DIR__
)

Logger.configure(level: :none)

counter =
  defmodule Counter do
    use GenServer

    # リンクせずに起動し、頼んだプロセスが終わっても残るようにする
    def start(name), do: GenServer.start(__MODULE__, 0, name: name)

    @impl true
    def init(count), do: {:ok, count}

    @impl true
    def handle_call({:add, n}, _from, count) do
      {:reply, count + n, count + n}
    end
  end

Cluster.start("a")
{_peer, b} = Cluster.start_peer("b")
Cluster.copy_module(counter, b)

# {:global, 名前} なら、つながったノード全体で1つになる
name = {:global, :counter}
{:ok, _} = Counter.start(name)
{:error, {:already_started, _}} = :erpc.call(b, Counter, :start, [name])

IO.inspect(GenServer.call(name, {:add, 1}), label: "aから足す")

from_b = :erpc.call(b, GenServer, :call, [name, {:add, 5}])
IO.inspect(from_b, label: "bから足す")
