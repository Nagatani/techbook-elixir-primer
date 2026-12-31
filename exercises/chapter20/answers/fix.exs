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

# カウンターは、bのほうにだけいる
{:ok, _} = :erpc.call(b, Counter, :start, [Counter])

try do
  # 名前だけでは、自分のノードを探す。ノードと組にして渡す
  IO.inspect(GenServer.call({Counter, b}, {:add, 1}), label: "合計")
catch
  :exit, {:noproc, _} -> IO.puts("相手がいない")
end
