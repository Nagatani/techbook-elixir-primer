defmodule Drill.GenServerBasics do
  use Drill, title: "GenServer", chapter: 10

  defmodule Tally do
    use GenServer

    # 呼び出す側で動く関数
    def start_link(votes \\ %{}),
      do: GenServer.start_link(__MODULE__, votes)

    def vote(pid, option), do: GenServer.cast(pid, {:vote, option})
    def votes(pid), do: GenServer.call(pid, :votes)
    def where(pid), do: {self(), GenServer.call(pid, :where)}

    # GenServerのプロセスで動く関数
    @impl true
    def init(votes), do: {:ok, votes}

    @impl true
    def handle_cast({:vote, option}, votes) do
      {:noreply, Map.update(votes, option, 1, &(&1 + 1))}
    end

    @impl true
    def handle_call(:votes, _from, votes), do: {:reply, votes, votes}
    def handle_call(:where, _from, votes), do: {:reply, self(), votes}

    def handle_call(:reset, _from, votes), do: {:reply, votes, %{}}

    @impl true
    def handle_info(:tick, votes),
      do: {:noreply, Map.put(votes, :tick, 1)}
  end

  drill "起動と問い合わせ", "init が返した値が、最初の状態になる。" do
    {:ok, pid} = Tally.start_link(%{"カレー" => 1})
    assert Tally.votes(pid) == __(%{"カレー" => 1})
  end

  drill "cast のあとの call",
        "同じプロセスから送った順に処理される。call は前の cast のあとになる。" do
    {:ok, pid} = Tally.start_link()
    assert Tally.vote(pid, "寿司") == __(:ok)
    Tally.vote(pid, "寿司")
    assert Tally.votes(pid) == __(%{"寿司" => 2})
  end

  drill "どのプロセスで動くか",
        "公開関数は呼び出した側、コールバックはGenServer側で動く。" do
    {:ok, pid} = Tally.start_link()
    {client, server} = Tally.where(pid)
    assert client == self() == __(true)
    assert server == pid == __(true)
  end

  drill "返事と次の状態", "{:reply, 返事, 次の状態} の順に書く。" do
    {:ok, pid} = Tally.start_link(%{a: 1})
    assert GenServer.call(pid, :reset) == __(%{a: 1})
    assert Tally.votes(pid) == __(%{})
  end

  drill "それ以外の手紙", "send で届いた手紙は handle_info が受ける。" do
    {:ok, pid} = Tally.start_link()
    send(pid, :tick)
    assert Tally.votes(pid) == __(%{tick: 1})
  end

  drill "コールバックは普通の関数",
        "プロセスを起動しなくても、直接呼んで試せる。" do
    assert Tally.handle_cast({:vote, "寿司"}, %{}) ==
             __({:noreply, %{"寿司" => 1}})
  end

  drill "状態は互いに独立", "同じモジュールから、いくつでも起動できる。" do
    {:ok, a} = Tally.start_link()
    {:ok, b} = Tally.start_link()
    Tally.vote(a, "カレー")
    assert Tally.votes(a) == __(%{"カレー" => 1})
    assert Tally.votes(b) == __(%{})
  end

  defmodule Named do
    use GenServer

    def start_link(n),
      do: GenServer.start_link(__MODULE__, n, name: __MODULE__)

    def get, do: GenServer.call(__MODULE__, :get)
    @impl true
    def init(n), do: {:ok, n}
    @impl true
    def handle_call(:get, _from, n), do: {:reply, n, n}
  end

  drill "名前を付ける", "同じ名前では、1つしか起動できない。" do
    {:ok, pid} = Named.start_link(1)
    assert Named.get() == __(1)
    assert Process.whereis(Named) == pid
    assert Named.start_link(2) == __({:error, {:already_started, pid}})
  end

  defmodule Picky do
    use GenServer
    @impl true
    def init(n) when n > 0, do: {:ok, n}
    def init(_), do: {:stop, :invalid}
  end

  drill "起動を断る", "init が :stop を返すと、start は :error を返す。" do
    assert GenServer.start(Picky, 0) == __({:error, :invalid})
    assert {:ok, _pid} = GenServer.start(Picky, 1)
  end

  defmodule Slow do
    use GenServer
    @impl true
    def init(_), do: {:ok, 0}
    @impl true
    def handle_call(:work, _from, n) do
      Process.sleep(80)
      {:reply, :ok, n + 1}
    end

    def handle_call(:done, _from, n), do: {:reply, n, n}
  end

  drill "時間切れ", "呼んだ側が exit する。頼んだ仕事は取り消されない。" do
    {:ok, pid} = GenServer.start_link(Slow, nil)

    result =
      try do
        GenServer.call(pid, :work, 20)
      catch
        :exit, {:timeout, _} -> :timeout
      end

    assert result == __(:timeout)
    assert GenServer.call(pid, :done) == __(1)
  end

  drill "1件ずつ処理する", "3人が同時に頼んでも、80ミリ秒の仕事が1列に並ぶ。" do
    {:ok, pid} = GenServer.start_link(Slow, nil)

    {micro, _} =
      :timer.tc(fn ->
        1..3
        |> Enum.map(fn _ ->
          Task.async(fn -> GenServer.call(pid, :work) end)
        end)
        |> Task.await_many()
      end)

    assert micro > 240_000 == __(true)
  end

  defmodule Lazy do
    use GenServer
    @impl true
    def init(parent), do: {:ok, {parent, :loading}, {:continue, :load}}
    @impl true
    def handle_continue(:load, {parent, :loading}) do
      {:noreply, {parent, :ready}}
    end

    @impl true
    def handle_call(:state, _from, {_, status} = state) do
      {:reply, status, state}
    end
  end

  drill "重い準備を後に回す",
        "handle_continue は、init の直後、ほかの手紙より先に動く。" do
    {:ok, pid} = GenServer.start_link(Lazy, self())
    assert GenServer.call(pid, :state) == __(:ready)
  end

  drill "後で返事をする", ":noreply で返事を保留し、GenServer.reply で返せる。" do
    defmodule Later do
      use GenServer
      def init(_), do: {:ok, nil}

      def handle_call(:ask, from, _) do
        Process.send_after(self(), {:answer, from}, 10)
        {:noreply, nil}
      end

      def handle_info({:answer, from}, state) do
        GenServer.reply(from, "お待たせしました")
        {:noreply, state}
      end
    end

    {:ok, pid} = GenServer.start_link(Later, nil)
    assert GenServer.call(pid, :ask) == __("お待たせしました")
  end

  defmodule Stack do
    use GenServer
    @impl true
    def init(items), do: {:ok, items}
    @impl true
    def handle_call(:pop, _from, []), do: {:reply, nil, []}

    def handle_call(:pop, _from, [top | rest]),
      do: __({:reply, top, rest})

    @impl true
    def handle_cast({:push, item}, items),
      do: __({:noreply, [item | items]})
  end

  drill "自分で書く", "すぐ上の Stack の2つの節を完成させる。" do
    {:ok, pid} = GenServer.start_link(Stack, [1])
    GenServer.cast(pid, {:push, 2})
    assert GenServer.call(pid, :pop) == 2
    assert GenServer.call(pid, :pop) == 1
    assert GenServer.call(pid, :pop) == nil
  end
end
