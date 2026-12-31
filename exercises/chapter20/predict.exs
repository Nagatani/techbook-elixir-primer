# 課題1: 実行する前に、3つの結果を紙に書く

Code.require_file(
  "../../sample-code/chapter20/cluster.exs",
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

# 同じ名前で、2つのノードに1つずつ起動する
{:ok, _} = Counter.start(Counter)
{:ok, _} = :erpc.call(b, Counter, :start, [Counter])

IO.inspect(GenServer.call(Counter, {:add, 1}), label: "ア")
IO.inspect(GenServer.call({Counter, b}, {:add, 5}), label: "イ")
IO.inspect(GenServer.call(Counter, {:add, 1}), label: "ウ")
