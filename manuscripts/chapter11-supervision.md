# <b>11章</b> <span>リンクとスーパーバイザー</span><small>落ちても立ち直るしくみ</small>

## 本章の学習目標

- リンクとモニターの違いを説明できる
- スーパーバイザーで子プロセスを自動的に再起動できる
- 再起動の戦略を、プロセス同士の依存関係から選べる
- 再起動で直る失敗と、直らない失敗を区別できる

## 落ちることを、なぜ前提にできるのか

例外が起きたら`catch`で受け止め、プログラムを落とさないようにする。
多くの言語では、それがよい習慣とされています。落ちれば、全員の接続が切れるからです。

Erlangの世界には、「let it crash（落ちるに任せる）」という言葉があります。
投げやりに聞こえますが、エラーを無視するという意味ではありません。
選択肢にない投票や入力の間違いなど、起こるとわかっている失敗は、第7章のとおり`{:error, 理由}`で返して対処します。

落ちるに任せるのは、想定していなかった失敗です。
壊れているおそれのある状態を抱えたまま動き続けるより、そのプロセスを終わらせて、正しいとわかっている初期状態からやり直します。
それができるのは、次の2つがそろっているからです。

- 状態がプロセスごとに分かれていて、落ちても、ほかのプロセスのデータを壊さない
- 落ちたことを別のプロセスが知り、代わりを起動できる

1つ目は、第9章で確かめました。本章では、2つ目のしくみを見ていきます。

## プロセスの終わりを知る

プロセスの終わりを知る方法は、2つあります。
**モニター**は、相手の終わりをメッセージで知らせてもらう関係です。**リンク**は、異常が起きたら一緒に終わる関係です。

<span class="listing-number">**サンプルコード11-1**　monitor.exs</span>

```elixir
Logger.configure(level: :none)

# 見張るだけ。終わったことが、メッセージで届く
pid = spawn(fn -> raise "計算に失敗" end)
ref = Process.monitor(pid)

receive do
  {:DOWN, ^ref, :process, ^pid, {error, _stack}} ->
    IO.puts("モニター: #{Exception.message(error)}")
end

# リンクした相手が異常終了すると、自分も終わる
parent =
  spawn(fn ->
    spawn_link(fn -> raise "計算に失敗" end)
    Process.sleep(:infinity)
  end)

ref = Process.monitor(parent)

receive do
  {:DOWN, ^ref, :process, ^parent, _reason} ->
    IO.puts("リンク: 眠っていただけの親も、一緒に終わった")
end

# すでにいない相手を見張っても、すぐに知らせが来る
ref = Process.monitor(pid)

receive do
  {:DOWN, ^ref, :process, ^pid, reason} ->
    IO.puts("もういない相手: #{inspect(reason)}")
end
```

実行結果：

```
モニター: 計算に失敗
リンク: 眠っていただけの親も、一緒に終わった
もういない相手: :noproc
```

`Process.monitor/1`で見張ると、相手が終わったときに`{:DOWN, 目印, :process, 相手, 理由}`が届きます。
見張っている側は、何も影響を受けません。知らせを読んで、どうするかを自分で決めます。
第10章の`GenServer.call/2`も、内側ではモニターを使っています。相手が落ちたときに、5秒待たずに失敗できたのは、このためです。

`spawn_link/1`で起動した子とは、リンクでつながります。
子が例外で終わると、眠っていただけの親も一緒に終わりました。
困ったしくみに見えますが、片方が欠けると意味のない仲間を、まとめて片付けるのに役立ちます。
画面の処理が終わったのに、その画面のための計算だけが動き続ける、といったことを防げます。

正常に終わったとき（理由が`:normal`のとき）は、リンクの相手は終わりません。

| | モニター | リンク |
|---|---|---|
| 向き | 見張る側から相手への一方向 | 両方向 |
| 相手が異常終了したら | メッセージが届く | 自分も終わる |
| 使う場面 | 結果や終わりを知りたい | 運命を共にする |

`GenServer.start_link/2`や`Agent.start_link/2`の`link`は、このリンクのことです。
起動した側とつながるので、誰にも気付かれずに落ちたままになることを防げます。

### 一緒に終わらず、知らせとして受け取る

リンクしていても、自分は終わらずに、相手の終わりを知らせとして受け取る設定があります。

<span class="listing-number">**サンプルコード11-1**　trap_exit.exs</span>

```elixir
Logger.configure(level: :none)

# 一緒に終わる代わりに、知らせとして受け取る設定
Process.flag(:trap_exit, true)

pid = spawn_link(fn -> exit(:broken) end)

receive do
  {:EXIT, ^pid, reason} ->
    IO.puts("知らせが届いた: #{inspect(reason)}")
end

IO.puts("自分は、まだ動いている")
```

実行結果：

```
知らせが届いた: :broken
自分は、まだ動いている
```

`Process.flag(:trap_exit, true)`が、その設定です。相手の終わりが、`{:EXIT, 相手, 理由}`というメッセージに変わります。
この1行を消すと、何が表示されるでしょうか。
答えは、`** (EXIT from #PID<0.101.0>) :broken`というエラーだけです。スクリプト自体が相手の終わりに巻き込まれ、2つの表示は、どちらも実行されません。

| 起こる順番 | 設定なし | 設定あり |
|---|---|---|
| 1. 子が`:broken`で終わる | リンクから知らせが来る | リンクから知らせが来る |
| 2. 自分は | 同じ理由で終わる | `{:EXIT, 子, :broken}`を受け取る |
| 3. そのあと | 何も実行されない | 続きを実行できる |

自分のコードで、この設定を使うことはあまりありません。使うのは、次に出てくる見張り役です。

## スーパーバイザーに任せる

**スーパーバイザー**は、この設定を使い、子プロセスを見張ることだけを仕事にするプロセスです。子が落ちると、決められた方法で起動し直します。

まず、`try`と`catch`で守る書き方から見ておきましょう。
票を数えているところに、空の票が紛れ込みます。

※ここではJavaで表現しますが、例外のある言語なら、同じことが起こります。わざと、確認の順番を間違えたコードにしています。

<span class="listing-number">**サンプルコード11-2**　Tally.java</span>

```java
class Tally {
    int total = 0;
    final Map<String, Integer> votes = new HashMap<>();

    void add(String option) {
        total++;
        // 合計を増やしたあとで、失敗に気づく
        if (option.isBlank())
            throw new IllegalArgumentException("空の票");
        votes.merge(option, 1, Integer::sum);
    }
}

void main() {
    var tally = new Tally();
    for (var option : List.of("寿司", "", "カレー")) {
        try {
            tally.add(option);
        } catch (IllegalArgumentException e) {
            IO.println("記録して続ける: " + e.getMessage());
        }
    }
    int sum = tally.votes.values().stream().mapToInt(n -> n).sum();
    IO.println("合計 " + tally.total + "、内訳を足すと " + sum);
}
```

実行結果：

```
記録して続ける: 空の票
合計 3、内訳を足すと 2
```

例外を受け止めたので、プログラムは最後まで動きました。
しかし、合計は3で、内訳を足すと2です。`total`を増やしたあとで例外が起き、途中まで進んだ変更が残ってしまいました。
確認を先に書けば、このコードは直ります。難しいのは、想定していない例外が、どの行で起きるかを、すべて予想することです。
受け止めたあとの`tally`が正しいかどうかは、`catch`を書く人にはわかりません。

同じ間違いが起きる処理を、スーパーバイザーの下に置いてみます。

<span class="listing-number">**サンプルコード11-2**　supervised.exs</span>

```elixir
Logger.configure(level: :none)

defmodule Tally do
  use GenServer

  def start_link(_arg) do
    GenServer.start_link(__MODULE__, nil, name: __MODULE__)
  end

  def add(option), do: GenServer.cast(__MODULE__, {:add, option})
  def votes, do: GenServer.call(__MODULE__, :votes)

  @impl true
  def init(_arg), do: {:ok, %{}}

  # 空の票が来ることは、考えていない
  @impl true
  def handle_cast({:add, option}, votes) when option != "" do
    {:noreply, Map.update(votes, option, 1, &(&1 + 1))}
  end

  @impl true
  def handle_call(:votes, _from, votes), do: {:reply, votes, votes}
end

{:ok, _sup} = Supervisor.start_link([Tally], strategy: :one_for_one)

Tally.add("寿司")
IO.inspect(Tally.votes(), label: "はじめ")

old = Process.whereis(Tally)
Tally.add("")
Process.sleep(50)
IO.inspect(Process.whereis(Tally) != old, label: "置き換わったか")

Tally.add("カレー")
IO.inspect(Tally.votes(), label: "立て直したあと")
```

実行結果：

```
はじめ: %{"寿司" => 1}
置き換わったか: true
立て直したあと: %{"カレー" => 1}
```

何が起きたのかを、順に追ってみましょう。

| 出来事 | `Tally`のプロセス | 持っている状態 |
|---|---|---|
| 監視下で起動した | 1つ目 | `%{}` |
| 「寿司」が届いた | 1つ目 | `%{"寿司" => 1}` |
| 空の票が届いた | 1つ目が落ちた | 1つ目と一緒に消えた |
| 監視役が`start_link/1`を呼んだ | 2つ目 | `%{}` |
| 「カレー」が届いた | 2つ目 | `%{"カレー" => 1}` |

空の票はどの節にも合わないので、`Tally`のプロセスは落ちました。
すぐに、空のマップから始まる新しいプロセスに置き換わり、次の票を受け付けています。食い違った合計は、どこにも残りません。

`handle_cast/2`が新しい状態を返す前に落ちれば、変更は状態に入りません。
値を書き換えないElixirでは、「途中まで変わった状態」が、そもそも生まれにくくなっています。

一方で、先に入れた「寿司」の票は消えました。立て直せるのはプロセスであって、データではありません。この問題は、章の後半で考えます。

`Tally`のコードには、復旧のための処理が1行もありません。
`Supervisor.start_link/2`に、見張る相手の一覧を渡しただけです。
処理するコードと、失敗したときのコードが別の場所に分かれるので、普段の流れを読むときに、`catch`をかき分けずに済みます。

### 起動し直さないと、どうなるか

監視役の仕事を確かめるために、「起動し直さない」設定に変えてみます。
`use GenServer`の行を、次のようにしました。

```elixir
use GenServer, restart: :temporary
```

空の票を送ったあとの、`Tally.votes()`はどうなるでしょうか。空のマップが返るでしょうか。

```
** (exit) exited in: GenServer.call(Tally, :votes, 5000)
    ** (EXIT) no process: the process is not alive or there's no process currently associated with the given name, possibly because its application isn't started
```

返ってきたのは、「そのプロセスはいない」というエラーでした。
落ちたことよりも、落ちたあとに誰も起動し直さないことが、利用者を困らせます。監視役が受け持っているのは、この部分です。

### 子の起動のしかたを伝える

一覧に`Tally`とだけ書いて起動できたのは、`use GenServer`が`child_spec/1`という関数を用意してくれたからです。
起動に使う関数や、再起動の方針をまとめたマップを返します。

`{PollServer, poll}`のように書くと、2番目の値が`start_link/1`の引数になります。

方針は、`use GenServer, restart: :transient`のように変えられます。

| `restart:` | 終わったときの動き | 向いているもの |
|---|---|---|
| `:permanent`（既定） | どんな終わり方でも起動し直す | いつも動いていてほしいサーバー |
| `:transient` | 異常終了のときだけ起動し直す | 役目を終えたら、自分から終わるもの |
| `:temporary` | 起動し直さない | 失敗したら、それで構わない仕事 |

これまで`spawn/1`で起動したプロセスは、誰にも見張られていませんでした。
本番のコードでは、長く動くプロセスは、必ずスーパーバイザーの下に置いてください。

## 再起動の戦略を選ぶ

子が複数あるとき、1つが落ちたら、ほかはどうするのでしょうか。
3つ並んだ子の、2番目だけを落として比べます。

<span class="listing-number">**サンプルコード11-3**　strategies.exs</span>

```elixir
Logger.configure(level: :none)

defmodule Part do
  use Agent

  def start_link(name), do: Agent.start_link(fn -> 0 end, name: name)

  def child_spec(name) do
    %{id: name, start: {__MODULE__, :start_link, [name]}}
  end
end

names = [:first, :second, :third]

for strategy <- [:one_for_one, :one_for_all, :rest_for_one] do
  children = Enum.map(names, &{Part, &1})
  {:ok, sup} = Supervisor.start_link(children, strategy: strategy)

  before = Map.new(names, &{&1, Process.whereis(&1)})
  Process.exit(before.second, :kill)
  Process.sleep(50)

  # pidの変わったものが、起動し直されたプロセス
  restarted = Enum.filter(names, &(Process.whereis(&1) != before[&1]))
  IO.puts("#{strategy}: #{inspect(restarted)}")
  Supervisor.stop(sup)
end
```

実行結果：

```
one_for_one: [:second]
one_for_all: [:first, :second, :third]
rest_for_one: [:second, :third]
```

`child_spec/1`は、同じモジュールの子を区別できるように、`id`を付けるために自分で書きました。

戦略は、子どもたちの頼り合い方で選びます。

| 戦略 | 起動し直す範囲 | 選ぶとき |
|---|---|---|
| `:one_for_one` | 落ちたものだけ | 子が互いに頼っていない |
| `:one_for_all` | すべて | 全員がそろっていないと働けない |
| `:rest_for_one` | 落ちたものと、その後ろ | 後ろの子が、前の子に頼っている |

子は、一覧に書いた順に1つずつ起動し、終わるときは逆の順に止まります。
頼られるものを先に、頼るものを後ろに並べるのが決まりです。

<figure>
<img src="images/diagrams/chapter11-strategies.svg" alt="1つの監視役の下に、票の預かり役、投票サーバー、結果の配信の3つが、この順に並ぶ。後ろのものは、前のものに頼っている">
<figcaption>頼られるものから順に並べる</figcaption>
</figure>

図の並びで、投票サーバーが落ちたとします。
預かり役は、影響を受けていません。結果の配信は、いなくなった投票サーバーのPIDを覚えているおそれがあるので、一緒に作り直すほうが安全です。このような並びには、`:rest_for_one`が合います。

### 再起動には、上限がある

起動するたびに落ちるプロセスを、無限に起動し直しても、CPUを使い続けるだけです。
スーパーバイザーには、再起動の回数の上限があります。

<span class="listing-number">**サンプルコード11-4**　max_restarts.exs</span>

```elixir
Logger.configure(level: :none)

defmodule Broken do
  use GenServer

  def start_link(_), do: GenServer.start_link(__MODULE__, nil)

  # 起動はできるが、すぐに落ちる
  @impl true
  def init(_) do
    send(:reporter, :started)
    {:ok, nil, {:continue, :work}}
  end

  @impl true
  def handle_continue(:work, _state), do: raise("設定が間違っている")
end

defmodule Count do
  # 静かになるまで、起動の知らせを数える
  def started(count \\ 0) do
    receive do
      :started -> started(count + 1)
    after
      200 -> count
    end
  end
end

Process.register(self(), :reporter)

# スーパーバイザーが終わったことを、知らせとして受け取る
Process.flag(:trap_exit, true)

{:ok, sup} =
  Supervisor.start_link([Broken],
    strategy: :one_for_one,
    max_restarts: 3
  )

receive do
  {:EXIT, ^sup, reason} -> IO.inspect(reason, label: "監視役も終わった")
end

IO.puts("起動した回数: #{Count.started()}")
```

実行結果：

```
監視役も終わった: :shutdown
起動した回数: 4
```

`{:ok, nil, {:continue, :work}}`は、「起動は終わったことにして、続きを`handle_continue/2`で行う」という戻り値です。ここでは、起動した直後に落ちる状況を作るために使いました。

はじめの1回と、3回の再起動で、合わせて4回起動しました。
4回目に落ちたところで上限を超え、スーパーバイザーは自分も終わりました。既定では、5秒間に3回までです。
`max_restarts:`と`max_seconds:`で変えられます。

監視役が終わるのは、あきらめたからではなく、自分の監視役に知らせるためです。
そのスーパーバイザーを、さらに別のスーパーバイザーが見張っていれば、今度はその方針に従って、もっと広い範囲がまとめて作り直されます。
小さく直せない問題は、範囲を広げて直す。それでも直らなければ、最後はアプリケーション全体が止まり、人が気付きます。
この組み立てを**監視ツリー**と呼び、次の章で作ります。

上限は、1つのスーパーバイザーの下にいる子の、合計の回数です。
無関係な子をたくさん並べると、1つの不調で全員が巻き込まれます。これも、次の章で確かめます。

## 失われる状態をどう扱うか

再起動したプロセスは、`init/1`からやり直します。落ちる前の状態は、残っていません。
残すことが、いつも正しいわけでもありません。落ちた原因が状態にあるなら、同じ状態を戻すと、また同じ場所で落ちます。

まず、状態を分けて考えます。

| 状態の種類 | 例 | 置き場所 |
|---|---|---|
| 失っても、作り直せる | 集計の結果、一時的な写し | プロセスのなか |
| 失うと、少し不便になる | 開いている画面の並び順 | プロセスのなか、またはブラウザー |
| 失ってはいけない | 投票した票、注文、支払い | データベース |

プロセスの異常だけに備えるなら、別のプロセスに預ける方法もあります。

<span class="listing-number">**サンプルコード11-5**　keeper.exs</span>

```elixir
Logger.configure(level: :none)

defmodule Keeper do
  use Agent

  # 預かるだけの、単純なプロセス
  def start_link(_) do
    Agent.start_link(fn -> 0 end, name: __MODULE__)
  end

  def load, do: Agent.get(__MODULE__, & &1)
  def save(count), do: Agent.update(__MODULE__, fn _ -> count end)
end

defmodule Counter do
  use GenServer

  def start_link(_) do
    GenServer.start_link(__MODULE__, nil, name: __MODULE__)
  end

  def add(n), do: GenServer.call(__MODULE__, {:add, n})

  # 預けた値から始める
  @impl true
  def init(_), do: {:ok, Keeper.load()}

  @impl true
  def handle_call({:add, n}, _from, count) do
    # 計算が済んでから預け、預けてから返事をする
    new_count = count + n
    Keeper.save(new_count)
    {:reply, new_count, new_count}
  end
end

children = [Keeper, Counter]
{:ok, _} = Supervisor.start_link(children, strategy: :rest_for_one)

IO.puts("1回目: #{Counter.add(10)}")
Process.exit(Process.whereis(Counter), :kill)
Process.sleep(50)
IO.puts("落ちたあと: #{Counter.add(5)}")
```

実行結果：

```
1回目: 10
落ちたあと: 15
```

`Counter`が落ちても、`Keeper`が値を預かっているので、続きから数えられました。
`Keeper`は、預かることしかしません。複雑な計算をしないので、落ちる理由がほとんどありません。
落ちやすい仕事と、守りたい状態を、別のプロセスに分けたのです。

順番にも意味があります。
計算が無事に済んでから預けるので、計算の途中で落ちても、壊れた値は残りません。預けてから返事をするので、「受け付けた」と答えた値が消えることもありません。
`:rest_for_one`なので、`Keeper`が落ちれば`Counter`も作り直され、両者の食い違いは起こりません。

ただし、守れるのは、`Counter`が落ちたときだけです。Erlang VMや機械が止まれば、`Keeper`ごと消えます。
票を本当に守る方法は、第18章でデータベースと組み合わせます。

### 監視ツリーで直るもの、直らないもの

再起動が効くのは、「やり直せば、たぶんうまくいく」失敗です。
長く動くシステムで残りやすいのは、めったに起こらない組み合わせの不具合や、一時的な通信の失敗です。初期状態に戻せば、多くは再び動き始めます。

反対に、次のものは、再起動しても直りません。

- 計算の決まりが間違っている。落ちもしないので、スーパーバイザーは気付かない
- 設定の誤りや、いつも同じ値で落ちる不具合。上限まで繰り返して、上に広がる
- 接続先のデータベースが、長い時間止まっている
- メモリを使い切るなど、Erlang VM全体が止まる問題

監視ツリーは、原因を直してくれるわけではありません。被害を小さくし、直すまでの時間をかせぐしくみです。
落ちた記録は必ずログに残るので、見なかったことにせず、原因を調べてください。

## QuickPollを育てる

投票サーバーを、スーパーバイザーの下に置きます。

<span class="listing-number">**サンプルコード11-6**　supervised_poll.exs</span>

```elixir
Code.require_file("poll.ex", __DIR__)
Logger.configure(level: :none)

defmodule PollServer do
  use GenServer

  def start_link(poll) do
    GenServer.start_link(__MODULE__, poll, name: __MODULE__)
  end

  def vote(voter, option) do
    GenServer.call(__MODULE__, {:vote, voter, option})
  end

  def results, do: GenServer.call(__MODULE__, :results)

  @impl true
  def init(poll), do: {:ok, poll}

  @impl true
  def handle_call({:vote, voter, option}, _from, poll) do
    case Poll.vote(poll, voter, option) do
      {:ok, new_poll} -> {:reply, :ok, new_poll}
      error -> {:reply, error, poll}
    end
  end

  def handle_call(:results, _from, poll) do
    {:reply, Poll.results(poll), poll}
  end
end

{:ok, poll} = Poll.new("昼食", ["カレー", "寿司"])
children = [{PollServer, poll}]
{:ok, _sup} = Supervisor.start_link(children, strategy: :one_for_one)

PollServer.vote("花子", "カレー")
IO.inspect(PollServer.results(), label: "落ちる前")

PollServer |> Process.whereis() |> Process.exit(:kill)
Process.sleep(50)

# 動き続けるが、票は失われる
IO.inspect(PollServer.results(), label: "再起動のあと")
IO.inspect(PollServer.vote("太郎", "寿司"), label: "投票できるか")
```

実行結果：

```
落ちる前: [{"カレー", 1}, {"寿司", 0}]
再起動のあと: [{"カレー", 0}, {"寿司", 0}]
投票できるか: :ok
```

第10章の`PollServer`から変えたのは、名前の付け方だけです。
`name: __MODULE__`を付けて起動し、呼び出すときは、PIDの代わりに名前を使います。
立て直されたプロセスは、前とは別のPIDになります。PIDを覚えていると、いなくなった相手を呼び続けてしまいますが、名前なら、いつも今の相手に届きます。

落としたあとも、太郎は投票できました。
ただし、花子の票は消えています。いまのQuickPollは、動き続けることはできても、票を守れません。

もう1つ、困ることがあります。
名前が`PollServer`の1つだけなので、「昼食」と「旅行」のように、2つの投票を同時に開けません。
次の章では、投票ごとにプロセスを増やし、それぞれに名前を付けます。

ログの出力は、実行結果を見やすくするために止めています。
冒頭の`Logger.configure(level: :none)`を消して実行し、落ちたときにどんな記録が残るかも見てください。何を受け取って、どこで落ちたかが、細かく書かれています。

## つまずきやすいところ

### 起動に失敗したときの、長いエラーを読む

監視ツリーが起動しないと、かっこが何重にもなったエラーが出ます。
設定ファイルがないと起動できないサーバーで、読み方を練習しましょう。

<span class="listing-number">**サンプルコード11-7**　start_failure.exs</span>

```elixir
Logger.configure(level: :none)

# 起動に失敗したときに、このスクリプトまで終わるのを防ぐ
Process.flag(:trap_exit, true)

defmodule Settings do
  use GenServer

  def start_link(path), do: GenServer.start_link(__MODULE__, path)

  @impl true
  def init(path) do
    case File.read(path) do
      {:ok, text} -> {:ok, text}
      {:error, reason} -> {:stop, {:cannot_read, path, reason}}
    end
  end
end

children = [{Settings, "poll.conf"}]
result = Supervisor.start_link(children, strategy: :one_for_one)
IO.inspect(result)
```

実行結果：

```
{:error,
 {:shutdown,
  {:failed_to_start_child, Settings, {:cannot_read, "poll.conf", :enoent}}}}
```

`init/1`から`{:stop, 理由}`を返すと、「準備ができないので、起動をやめる」という意味になります。

表示された値は、外側から内側へ、次のように読みます。

1. `{:error, ...}`: 起動に失敗した
2. `:shutdown`: スーパーバイザーは、自分も終わることにした
3. `:failed_to_start_child, Settings`: 起動できなかったのは、`Settings`という子
4. `{:cannot_read, "poll.conf", :enoent}`: その子が挙げた理由。`poll.conf`というファイルがない

外側の2つは、どんな失敗でもほとんど同じです。知りたいことは、いちばん内側にあります。
監視ツリーが深くなると、`:failed_to_start_child`が何度も現れます。最後に出てくるものまで、まっすぐ進んでください。

この形は、土台にあるErlangの`supervisor`が決めたものです。Elixirの`Supervisor`は、それを使いやすく包んでいます。Erlangで書かれた監視ツリーも、同じ順に読めます。

### スーパーバイザーに、仕事をさせない

「子を見張っているのだから、子への仕事の割り振りも任せよう」と考えたくなります。
しかし、スーパーバイザーには、起動と停止と見張りだけをさせます。`init/1`の戻り値の形もGenServerとは違うので、1つのモジュールで両方を兼ねることはできません。

仕事をするプロセスには、複雑な計算があり、落ちる可能性があります。見張る側まで一緒に落ちては、立て直す人がいなくなります。
仕事の割り振りが必要なら、そのためのGenServerを、子の1つとして並べてください。

## 本章のまとめ

本章では、プロセスが落ちることを前提に、立ち直るしくみを組み立てました。

- モニターは終わりを知らせてもらう関係、リンクは運命を共にする関係である
- スーパーバイザーは子を見張り、初期状態から起動し直す
- 戦略は、子どうしの頼り合い方で選び、頼られるものを先に並べる
- 再起動の上限を超えると、失敗は上のスーパーバイザーに伝わる
- 失ってはいけない状態は、落ちるプロセスの外に置く

## 章末演習

本章の演習課題は、GitHubリポジトリに用意しています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/exercises/chapter11/`</span>。
実際に手を動かしてコードを確認しながら理解を深めてください。

### 次のステップ

監視のしくみを組み合わせて、アプリケーション全体の構成を設計します。
基礎課題が完了したら、次の章に進みましょう。
