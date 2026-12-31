# <b>13章</b> <span>Task・Agent・ETSの使い分け</span><small>並行処理の道具箱</small>

## 本章の学習目標

- `Task`で複数の処理を同時に進め、失敗を扱える
- ETSで読み取りの多いデータを共有できる
- 必要な性質をもとに道具を選べる

## GenServerのほかに、何があるのか

GenServerは、状態を持ち、頼まれた仕事を順番にこなすプロセスでした。
どんな場面にも使えますが、少し大げさなときと、1つでは足りないときがあります。

- 3つのサービスに、同時に問い合わせたいだけ。状態は要らない
- 1,000通の通知を、相手に負担をかけない速さで送りたい
- たくさんの人が同じ結果を読みに来て、1つのプロセスでは答えきれない

本章では、このような場面のための道具を紹介します。
種類が増えるので、最後に選び方を表にまとめます。

## Taskで同時に進める

**Task**は、1回の仕事をして終わるプロセスです。
200ミリ秒かかる問い合わせを3つ、順番に行う場合と、同時に行う場合で比べます。

<span class="listing-number">**サンプルコード13-1**　tasks.exs</span>

```elixir
defmodule Shop do
  # 外部サービスへの問い合わせの代わり
  def price(name) do
    Process.sleep(200)
    {name, String.length(name) * 300}
  end
end

names = ["カレー", "寿司", "ラーメン"]

measure = fn label, work ->
  {time, prices} = :timer.tc(work)
  IO.puts("#{label}: #{div(time, 1000)}ミリ秒")
  prices
end

measure.("1つずつ", fn -> Enum.map(names, &Shop.price/1) end)

prices =
  measure.("同時に", fn ->
    names
    |> Enum.map(fn name -> Task.async(fn -> Shop.price(name) end) end)
    |> Task.await_many()
  end)

IO.inspect(prices)
```

実行結果：

```
1つずつ: 603ミリ秒
同時に: 201ミリ秒
[{"カレー", 900}, {"寿司", 600}, {"ラーメン", 1200}]
```

`Task.async/1`は、関数を新しいプロセスで動かし、すぐに戻ります。
`Task.await_many/1`は、すべての結果がそろうのを待ちます。結果は、終わった順ではなく、頼んだ順に並びます。1つだけ待つなら`Task.await/1`です。

第9章で書いた`spawn`、`make_ref`、`receive`の組み合わせが、この2つの関数に収まっていると考えてください。待つ時間の上限は、既定で5秒です。

時間は、600ミリ秒から200ミリ秒になりました。
待ち時間の多い仕事は、このように同時に進めると、大きく短くなります。
一瞬で終わる計算をTaskに分けても、起動やコピーの手間のほうが大きく、かえって遅くなります。

`async`と`await`という名前は、多くの言語にあります。

※ここではJavaで表現しますが、JavaScriptやC#の`async`・`await`でも、頼んでから待つ流れは同じです。

<span class="listing-number">**サンプルコード13-1**　Prices.java</span>

```java
record Price(String name, int yen) {}

// 外部サービスへの問い合わせの代わり
Price ask(String name) throws InterruptedException {
    Thread.sleep(200);
    return new Price(name, name.length() * 300);
}

void main() throws Exception {
    var names = List.of("カレー", "寿司", "ラーメン");
    long start = System.nanoTime();

    try (var executor = Executors.newVirtualThreadPerTaskExecutor()) {
        var futures = new ArrayList<Future<Price>>();
        for (var name : names) {
            futures.add(executor.submit(() -> ask(name)));
        }
        for (var future : futures) IO.println(future.get());
    }
    long time = (System.nanoTime() - start) / 1_000_000;
    IO.println("同時に: " + time + "ミリ秒");
}
```

実行結果：

```
Price[name=カレー, yen=900]
Price[name=寿司, yen=600]
Price[name=ラーメン, yen=1200]
同時に: 210ミリ秒
```

見た目も結果も、ほとんど同じです。
JavaScriptの`async`関数は、1つのスレッドのなかで、待ち時間のすき間に順番に進みます。ElixirのTaskは、それぞれが別のプロセスなので、計算の多い仕事でも、CPUコアの数だけ同時に進みます。

違いが出るのは、失敗したときです。

## 失敗を波及させない

Javaの`Future`では、`get()`を呼んだところで例外が投げられ、`catch`で受け止められます。
Elixirでも、同じように`try`で囲んでみます。

<span class="listing-number">**サンプルコード13-2**　failure.exs</span>

```elixir
Logger.configure(level: :none)

# 別のプロセスで動かし、最後まで進めたかを確かめる
run = fn label, work ->
  {pid, ref} = spawn_monitor(work)

  receive do
    {:DOWN, ^ref, :process, ^pid, :normal} ->
      IO.puts("#{label}: 最後まで動いた")

    {:DOWN, ^ref, :process, ^pid, _reason} ->
      IO.puts("#{label}: 途中で落ちた")
  end
end

run.("Task.async", fn ->
  try do
    Task.await(Task.async(fn -> raise "失敗" end))
  rescue
    _ -> IO.puts("ここには来ない")
  end
end)

run.("async_nolink", fn ->
  {:ok, sup} = Task.Supervisor.start_link()
  task = Task.Supervisor.async_nolink(sup, fn -> raise "失敗" end)

  case Task.yield(task, 1000) || Task.shutdown(task) do
    {:ok, value} -> IO.inspect(value)
    {:exit, _reason} -> IO.puts("失敗を、値として受け取った")
    nil -> IO.puts("時間内に終わらなかった")
  end
end)
```

実行結果：

```
Task.async: 途中で落ちた
失敗を、値として受け取った
async_nolink: 最後まで動いた
```

1つ目の結果は、「途中で落ちた」でした。`rescue`は、動いていません。

`Task.async/1`で起動したプロセスは、頼んだ側とリンクでつながっています。
Taskが例外で落ちると、第11章で見たとおり、頼んだ側も一緒に終わります。例外が投げられるのではなく、終了の合図が届くので、`rescue`では受け止められません。

不親切に見えますが、理由があります。
3つの問い合わせがそろわないと意味がない処理なら、1つが失敗した時点で、残りを続けても無駄です。まとめて終わらせ、最初からやり直すほうが合っています。

1つの失敗を、ほかに広げたくないときは、2つ目の書き方をします。
`Task.Supervisor`の下で、`async_nolink`を使ってTaskを起動すると、リンクでつながりません。
`Task.yield/2`は、時間内に終われば`{:ok, 値}`、落ちれば`{:exit, 理由}`、まだ終わっていなければ`nil`を返します。
`nil`のまま放置すると、仕事が裏で続いてしまうので、`Task.shutdown/1`で止めています。
間にある`||`は、左側が`nil`か`false`のときだけ、右側を実行します。

| やりたいこと | 書き方 |
|---|---|
| 全部そろわなければ意味がない | `Task.async/1`と`Task.await/2` |
| 失敗したものだけを、別に扱う | `Task.Supervisor.async_nolink/2`と`Task.yield/2` |
| 結果を待たない（通知やメールの送信など） | `Task.Supervisor.start_child/2` |

3行目の場面で、`spawn/1`を使ってはいけません。
誰にも見張られません。アプリケーションを止めるときも、送りかけの仕事を待ってもらえません。

## Task.async_streamで数を抑える

1,000人に通知を送るとき、1,000個のTaskを同時に動かすことは、Erlang VMにとっては簡単です。
困るのは、相手のほうです。メールのサービスやデータベースに、1,000件の依頼が一斉に押し寄せます。

`Task.async_stream/3`は、同時に動かす数に上限を付けて、一覧を順に処理します。

<span class="listing-number">**サンプルコード13-3**　async_stream.exs</span>

```elixir
defmodule Mail do
  # 同時に送っている数を数えながら、1通送る
  def send_to(user, counter) do
    now =
      Agent.get_and_update(counter, fn {now, max} ->
        {now + 1, {now + 1, max(now + 1, max)}}
      end)

    Process.sleep(20)
    Agent.update(counter, fn {now, max} -> {now - 1, max} end)
    {user, now}
  end
end

for limit <- [5, 50] do
  {:ok, counter} = Agent.start_link(fn -> {0, 0} end)

  {time, sent} =
    :timer.tc(fn ->
      1..100
      |> Task.async_stream(&Mail.send_to(&1, counter),
        max_concurrency: limit
      )
      |> Enum.count(&match?({:ok, _}, &1))
    end)

  {_, max} = Agent.get(counter, & &1)
  IO.puts("上限#{limit}: #{sent}通を#{div(time, 1000)}ミリ秒で送信")
  IO.puts("  同時に動いた最大の数 #{max}")
end
```

実行結果：

```
上限5: 100通を436ミリ秒で送信
  同時に動いた最大の数 5
上限50: 100通を42ミリ秒で送信
  同時に動いた最大の数 50
```

上限を5にすると、同時に動いたのは最大で5つでした。1つ終わるたびに、次が始まります。
50に増やすと、時間は短くなり、相手への負担は10倍になります。
どこまで増やせるかは、相手しだいです。サービスの利用規約にある回数の制限や、データベースの接続の数に合わせてください。

`max_concurrency:`を省略すると、CPUコアの数になります。計算が中心の仕事なら、そのままで構いません。
待ち時間が中心の仕事では、少なすぎることが多いので、自分で決めます。

結果は1つずつ`{:ok, 値}`の形で返ります。
`Task.async_stream/3`は、名前のとおりStreamです。`Enum`の関数などで取り出すまで、仕事は始まりません。

ここでも、1つの失敗が全体に波及します。
通知のように、1件の失敗で全体を止めたくない場合は、`Task.Supervisor.async_stream_nolink/4`を使うと、失敗が`{:exit, 理由}`として届きます。

## Agentは、いつ使うのか

第1章と第12章で使った**Agent**は、値を1つ預かるだけのプロセスです。
中身はGenServerです。値を読むときも変えるときも、関数を渡して頼みます。

```elixir
{:ok, pid} = Agent.start_link(fn -> 0 end)
Agent.update(pid, fn n -> n + 1 end)
Agent.get(pid, fn n -> n end)
```

短く書けますが、できることは限られます。
時間を決めて動くことも、届いたメッセージに応えることもできません。使う側が好きな関数を渡せるので、状態の決まりが、あちこちに散らばりやすくなります。
渡した関数はAgentのプロセスで動くため、重い計算を渡すと、ほかの利用者を待たせます。

本書では、例を短くするためや、テストの補助に使っています。
アプリケーションの状態を持つなら、はじめからGenServerにしておくほうが、あとで困りません。

## ETSで読み取りを速くする

GenServerは、依頼を1つずつ処理します。
書き込みの順番を守るには都合がよいのですが、読むだけの人まで、同じ列に並ばせてしまいます。

**ETS**（Erlang Term Storage）は、Erlang VMに組み込まれた、メモリ上の表です。
プロセスのヒープとは別の場所にあり、複数のプロセスから直接読み書きできます。

<span class="listing-number">**サンプルコード13-4**　ets.exs</span>

```elixir
# 表を作る。名前が付くので、どのプロセスからも読める
:ets.new(:results, [:set, :named_table, :protected])

:ets.insert(:results, {"昼食", [{"寿司", 3}, {"カレー", 1}]})
:ets.insert(:results, {"旅行", [{"山", 2}, {"海", 2}]})

IO.inspect(:ets.lookup(:results, "昼食"), label: "読む")
IO.inspect(:ets.lookup(:results, "夕食"), label: "無いキー")

# 別のプロセスからも、メッセージを使わずに読める
read = Task.async(fn -> length(:ets.lookup(:results, "旅行")) end)
IO.inspect(Task.await(read), label: "別のプロセスから読めた行")

# 持ち主が終わると、表も消える
owner =
  spawn(fn ->
    :ets.new(:short_life, [:named_table])
    Process.sleep(:infinity)
  end)

Process.sleep(20)
IO.inspect(:ets.whereis(:short_life) != :undefined, label: "持ち主がいる")
Process.exit(owner, :kill)
Process.sleep(20)
IO.inspect(:ets.whereis(:short_life) != :undefined, label: "いなくなった")
```

実行結果：

```
読む: [{"昼食", [{"寿司", 3}, {"カレー", 1}]}]
無いキー: []
別のプロセスから読めた行: 1
持ち主がいる: true
いなくなった: false
```

ETSはErlangの機能なので、`:ets`と書いて呼び出します。
表の1行はタプルで、先頭の要素がキーです。`lookup/2`は、行のリストを返します。同じキーの行を1つしか持てない`:set`でも、結果はリストです。

表には、作ったプロセスという持ち主がいます。
持ち主が終わると、表も消えました。持ち主には、落ちにくい単純なプロセスを選びます。

誰が書き込めるかは、作るときに決めます。

| 指定 | 書き込める人 | 読める人 |
|---|---|---|
| `:protected`（既定） | 持ち主だけ | 全員 |
| `:public` | 全員 | 全員 |
| `:private` | 持ち主だけ | 持ち主だけ |

どれだけ違うのか、200人が5,000回ずつ、合わせて100万回読んで比べます。

<span class="listing-number">**サンプルコード13-5**　read_heavy.exs</span>

```elixir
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
```

実行結果：

```
GenServerから読む: 1486ミリ秒
ETSから読む: 60ミリ秒
```

この測定では、ETSのほうが20倍ほど速く終わりました。
GenServerでは、100万回の依頼が1列に並びます。ETSでは、読む人がそれぞれのCPUコアで、同時に表を読めます。

数字は、環境やデータの大きさで変わります。
100万回で1秒なので、GenServerも決して遅くはありません。1秒に300回しか読まれないものを、ETSに移す理由はありません。

### 共有すると、競合も戻ってくる

ETSは、「メモリを共有しない」というErlang VMの原則の、数少ない例外です。使うときは、次の3つに気を付けます。

**コピーは、なくならない。** 読み出した行は、読んだプロセスのヒープにコピーされます。大きな値を1行に入れると、読むたびに全体がコピーされます。

**読んでから書くと、更新が失われる。** 2つのプロセスが同じ値を読み、それぞれ1を足して書き戻すと、1回分が消えます。第9章のJavaの例と同じです。数を増やすだけなら、1回の操作で済む`:ets.update_counter/3`を使います。もっと安全なのは、書き込むプロセスを1つに決めることです。

**止めると消える。** 表はメモリに置かれます。データベースの代わりにはなりません。

ほとんど変わらない設定のような値には、`:persistent_term`という、コピーなしで読める置き場所もあります。書き換えるときの負担が大きいので、頻繁に変わる値には使いません。

## 道具の選び方

ここまでの道具を、選ぶ順に並べます。上から見ていき、足りるものがあれば、そこで止まります。

| 必要なこと | 道具 |
|---|---|
| 計算や変換 | 普通の関数 |
| 1回の仕事を、同時に、または裏で進める | `Task`と`Task.Supervisor` |
| 状態を持ち、順番に処理する。時間で動く | GenServer |
| 簡単な値を1つ預かる | `Agent` |
| 多くのプロセスが、同じ値を何度も読む | ETS |
| 止まっても失ってはいけない | データベース |

表の1行目が、いちばん大切です。
プロセスは、コードを整理するためではなく、実行するときの性質のために使います。同時に動かしたい、失敗を分けたい、状態を共有したい。そのどれかを、具体的に言えるときだけ選んでください。

迷ったら、簡単なほうで作り、遅いとわかってから変えます。
入り口の関数の形を保っておけば、中身をGenServerからETSに替えても、使う側のコードは変わりません。

## QuickPollを育てる

昼休みの直前、全員が投票の結果を何度も見に来る場面を考えます。
投票は1人1回でも、閲覧は何十倍にもなります。そこで、集計した結果をETSに置き、閲覧がサーバーの列に並ばないようにします。

表の持ち主は、`ResultCache`というGenServerです。

<span class="listing-number">**サンプルコード13-6**　result_cache.ex</span>

```elixir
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
```

`put/2`と`get/1`は、`GenServer.call/2`を使いません。呼び出した側のプロセスが、表を直接読み書きします。
GenServerにしたのは、表の持ち主として、監視ツリーの下に置くためだけです。

投票サーバーは、票が入るたびに、新しい結果を表に書きます。

<span class="listing-number">**サンプルコード13-6**　cached_results.exs</span>

```elixir
Code.require_file("poll.ex", __DIR__)
Code.require_file("result_cache.ex", __DIR__)

defmodule PollServer do
  use GenServer

  def start_link({id, poll}) do
    GenServer.start_link(__MODULE__, {id, poll}, name: __MODULE__)
  end

  def vote(voter, option) do
    GenServer.call(__MODULE__, {:vote, voter, option})
  end

  # 結果は、サーバーに頼まずに表から読む
  def results(id), do: ResultCache.get(id)

  @impl true
  def init({id, poll}), do: {:ok, publish(id, poll)}

  @impl true
  def handle_call({:vote, voter, option}, _from, {id, poll}) do
    case Poll.vote(poll, voter, option) do
      {:ok, new_poll} -> {:reply, :ok, publish(id, new_poll)}
      error -> {:reply, error, {id, poll}}
    end
  end

  defp publish(id, poll) do
    ResultCache.put(id, Poll.results(poll))
    {id, poll}
  end
end

{:ok, poll} = Poll.new("昼食", ["カレー", "寿司"])
children = [ResultCache, {PollServer, {"lunch", poll}}]
{:ok, _} = Supervisor.start_link(children, strategy: :rest_for_one)

PollServer.vote("花子", "寿司")
IO.inspect(PollServer.results("lunch"), label: "表から読む")

# サーバーが手を離せなくても、結果は読める
:sys.suspend(PollServer)
IO.inspect(PollServer.results("lunch"), label: "停止中でも読める")
```

実行結果：

```
表から読む: {:ok, [{"寿司", 1}, {"カレー", 0}]}
停止中でも読める: {:ok, [{"寿司", 1}, {"カレー", 0}]}
```

`results/1`の中身が、サーバーへの依頼から、表の読み出しに変わりました。使う側の書き方は、同じままです。

最後に、`:sys.suspend/1`で、投票サーバーをわざと止めました。
この状態で`GenServer.call/2`を使えば、時間切れになります。結果は表から読めるので、投票が詰まっていても、閲覧の画面は動き続けます。

その代わり、読める結果は、最後に書かれたものです。
投票が処理される直前に読めば、1票少ない結果が見えます。閲覧にはこれで十分ですが、「あなたの票を受け付けました」という返事は、これまでどおり`call`で確かめます。

この工夫は、最初から入れるものではありません。
第5部のQuickPollでは、結果もサーバーから読む簡単な形に戻します。閲覧が増えて詰まることがわかったら、この章に戻って加えてください。詰まりを見つける方法は、第21章で扱います。

これで、3部は終わりです。
プロセス、メッセージ、監視ツリーという、Erlang VMの中心の部品がそろいました。4部では、作ったものを安心して変えていくための道具を学びます。

## 本章のまとめ

本章では、GenServerのほかに使える、並行処理の道具を学びました。

- 1回の仕事はTaskで進め、失敗を分けたいときは`Task.Supervisor`を使う
- 同時に動かす数は、相手が受けられる量に合わせて決める
- 読み取りが集中する値は、ETSに置くと、同時に読める
- ETSでも、値はコピーされ、読んでから書く間の競合は起こる
- 関数で足りるなら関数を使い、道具は必要になってから足す

## 章末演習

本章の演習課題は、GitHubリポジトリに用意しています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/exercises/chapter13/`</span>。
実際に手を動かしてコードを確認しながら理解を深めてください。

### 次のステップ

並行に動くプログラムを、自動テストで確かめる方法を学びます。
基礎課題が完了したら、次の章に進みましょう。
