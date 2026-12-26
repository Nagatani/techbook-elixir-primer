# <b>9章</b> <span>プロセスとメッセージ</span><small>共有しない並行処理</small>

## 本章の学習目標

- `spawn`・`send`・`receive`でプロセスを動かせる
- ロックを使わずに状態を守る方法と、それでも残る競合を説明できる
- プロセスのメモリで、何が分かれ、何が共有されるかを説明できる

## ロックを使わずに、どう守るのか

複数のスレッドが同じ変数を書き換えるプログラムでは、ロックが欠かせません。
どこかで1つ書き忘れると、めったに起こらず、再現も難しい不具合になります。

Elixirには、書き換えられる共有変数がありません。
状態は1つのプロセスが持ち、ほかのプロセスは手紙を送って頼みます。
本章では、このしくみを3つの関数だけで組み立てます。便利な部品は次の章までお預けです。
裏側を一度自分で書いておくと、部品が何をしてくれるのかがよくわかります。

## プロセスを起動する

`spawn/1`に関数を渡すと、新しいプロセスがその関数を実行します。

<span class="listing-number">**サンプルコード9-1**　first_process.exs</span>

```elixir
IO.inspect(self(), label: "自分")

pid = spawn(fn -> IO.inspect(self(), label: "新しいプロセス") end)

Process.sleep(50)
IO.inspect(Process.alive?(pid), label: "まだ生きているか")

waiting = spawn(fn -> Process.sleep(:infinity) end)
{:memory, bytes} = Process.info(waiting, :memory)
IO.puts("プロセス1個のメモリ: #{bytes}バイト")
```

実行結果：

```
自分: #PID<0.101.0>
新しいプロセス: #PID<0.104.0>
まだ生きているか: false
プロセス1個のメモリ: 2624バイト
```

`#PID<...>`は、プロセスの宛先を表す値です。番号は実行するたびに変わります。
関数が終わると、プロセスも終わります。片付ける処理は要りません。

ここでいうプロセスは、OSのプロセスでもスレッドでもありません。
Erlang VMが自分で管理する実行の単位で、起動した直後のメモリは3KBほどです。
Javaの仮想スレッドを知っている人なら、軽さは同じくらいだと考えてください。
違いは軽さではなく、これから見ていく3つの性質にあります。

- メモリが分かれている
- 計算を続けるプロセスがあっても、ほかのプロセスに順番が回る
- 1つが落ちたことを、ほかのプロセスが知って対処できる（第11章）

## メッセージを送り、待ち受ける

プロセスは、それぞれ1つの郵便受け（メールボックス）を持ちます。
`send/2`は相手の郵便受けに手紙を入れ、`receive`は自分の郵便受けから手紙を取り出します。

<span class="listing-number">**サンプルコード9-2**　mailbox.exs</span>

```elixir
send(self(), {:log, "起動しました"})
send(self(), {:vote, "カレー"})
send(self(), {:vote, "寿司"})

receive do
  {:vote, option} -> IO.puts("最初の票: #{option}")
end

IO.inspect(Process.info(self(), :messages), label: "残った手紙")

receive do
  {:close, reason} -> IO.puts("締切: #{reason}")
after
  100 -> IO.puts("100ミリ秒待っても、締切の知らせは来ない")
end
```

実行結果：

```
最初の票: カレー
残った手紙: {:messages, [log: "起動しました", vote: "寿司"]}
100ミリ秒待っても、締切の知らせは来ない
```

いちばん古い手紙は`{:log, ...}`ですが、最初の`receive`は飛ばしました。
`receive`は古い順に手紙を調べ、パターンに合った最初の1通を取り出します。
合わなかった手紙は、捨てられずに残ります。

合う手紙がなければ、届くまで待ちます。
`after`を書くと、待つ時間の上限を決められます。書かなければ、いつまでも待ち続けます。

`send/2`は、手紙を入れたらすぐに戻ります。
相手が処理したかどうかも、相手が生きているかどうかもわかりません。
メソッドの呼び出しとは違い、頼んだ仕事の結果は返ってこないのです。

## 状態を持つプロセスを作る

値を書き換えられないのに、変わっていく状態をどう持つのでしょうか。
答えは再帰です。次の状態を引数にして、自分自身を呼び続けます。

<span class="listing-number">**サンプルコード9-3**　counter.exs</span>

```elixir
defmodule Counter do
  def start(count), do: spawn(fn -> loop(count) end)

  def add(pid, n), do: send(pid, {:add, n})

  def value(pid) do
    ref = make_ref()
    send(pid, {:value, self(), ref})

    receive do
      {^ref, count} -> {:ok, count}
    after
      1000 -> {:error, :timeout}
    end
  end

  defp loop(count) do
    receive do
      {:add, n} ->
        loop(count + n)

      {:value, from, ref} ->
        send(from, {ref, count})
        loop(count)
    end
  end
end

pid = Counter.start(0)
Counter.add(pid, 1)
Counter.add(pid, 2)
IO.inspect(Counter.value(pid), label: "合計")
```

実行結果：

```
合計: {:ok, 3}
```

`loop/1`の引数が、このプロセスの状態です。
手紙を1通受け取るたびに、新しい値で`loop/1`を呼び直します。
第5章で見たとおり、最後に自分を呼ぶ形ならスタックは積み上がりません。何日でも動き続けられます。

返事がほしいときは、`self()`で自分の宛先を手紙に入れます。
あわせて、`make_ref/0`で作った目印も送ります。
目印の付いた返事だけを待つので、郵便受けにほかの手紙があっても取り違えません。

使う側は、`Counter.add/2`と`Counter.value/1`を呼ぶだけです。
手紙の形はモジュールのなかに隠れているので、あとから変えられます。

## ロックがいらない理由と、残る競合

`Counter`の状態に触れるのは、`loop/1`を実行しているプロセスだけです。
何百のプロセスから同時に頼まれても、手紙は1通ずつ順番に処理されます。
2つの処理が同時に値を書き換えることは起こりません。ロックが要らないのは、このためです。

では、競合の心配はもうないのでしょうか。
在庫が1個の商品を、2人が同時に買う場面で確かめます。先に結果を予想してみてください。

<span class="listing-number">**サンプルコード9-4**　split_request.exs</span>

```elixir
defmodule Stock do
  def start(count), do: spawn(fn -> loop(count) end)

  def left(pid), do: ask(pid, :left)
  def take(pid), do: ask(pid, :take)
  def buy(pid), do: ask(pid, :buy)

  defp ask(pid, request) do
    ref = make_ref()
    send(pid, {self(), ref, request})

    receive do
      {^ref, reply} -> reply
    end
  end

  defp loop(count) do
    receive do
      {from, ref, request} ->
        {reply, count} = handle(request, count)
        send(from, {ref, reply})
        loop(count)
    end
  end

  defp handle(:left, count), do: {count, count}
  defp handle(:take, count), do: {:ok, count - 1}

  # 確認と更新を、1通で済ませる
  defp handle(:buy, count) when count > 0, do: {:ok, count - 1}
  defp handle(:buy, count), do: {:sold_out, count}
end

# 2人が同時に仕事をし、両方の結果を待つ
both = fn work ->
  parent = self()
  for _ <- 1..2, do: spawn(fn -> send(parent, {:done, work.()}) end)

  for _ <- 1..2 do
    receive do
      {:done, result} -> result
    end
  end
end

stock = Stock.start(1)

results =
  both.(fn ->
    left = Stock.left(stock)
    # 確認してから買うまでの、わずかな時間
    Process.sleep(10)
    if left > 0, do: Stock.take(stock), else: :sold_out
  end)

IO.inspect(results, label: "2通に分ける")
IO.inspect(Stock.left(stock), label: "残り")

stock = Stock.start(1)
results = both.(fn -> Stock.buy(stock) end)
IO.inspect(Enum.sort(results), label: "1通にまとめる")
IO.inspect(Stock.left(stock), label: "残り")
```

実行結果：

```
2通に分ける: [:ok, :ok]
残り: -1
1通にまとめる: [:ok, :sold_out]
残り: 0
```

最初の方法では、在庫が`-1`になりました。
2人とも、相手が買う前に残りを確かめたからです。
手紙は1通ずつ正しく処理されています。しかし、確認と購入の2通の間に、別の人の手紙が割り込みました。

`Stock.buy/1`は、確認と更新を1通の手紙で頼みます。
途中に割り込まれないので、2人目は`:sold_out`を受け取ります。

なくなるのは、メモリの同時書き換えです。順番の競合は残ります。
ロックで囲んでいた範囲を1通の手紙にまとめる、と覚えてください。

## 計算を続けても、ほかを止めない

1つの処理が計算を続けると、ほかの処理はどうなるのでしょうか。
CPUコアの2倍の数のプロセスに終わらない計算をさせて、軽い仕事を1つ頼みます。

<span class="listing-number">**サンプルコード9-5**　fair.exs</span>

```elixir
defmodule Busy do
  # 何も待たずに、計算だけを続ける
  def loop(n), do: loop(n + 1)
end

cores = System.schedulers_online()
busy = for _ <- 1..(cores * 2), do: spawn(fn -> Busy.loop(0) end)
Process.sleep(100)

parent = self()

{time, :pong} =
  :timer.tc(fn ->
    spawn(fn -> send(parent, :pong) end)

    receive do
      :pong -> :pong
    end
  end)

IO.puts("計算を続けるプロセス: #{length(busy)}個")
IO.puts("軽い仕事の応答: #{time}マイクロ秒")
Enum.each(busy, &Process.exit(&1, :kill))
```

実行結果：

```
計算を続けるプロセス: 16個
軽い仕事の応答: 66マイクロ秒
```

軽い仕事は、すぐに終わりました。時間は環境によって変わります。
Erlang VMのスケジューラーは、プロセスごとに仕事の量を数えています。
決まった量を使い切ったプロセスは、途中でも順番を譲ります。

イベントループを使う言語では、重い計算が1つあると、同じループの処理がすべて待たされます。
Java 25の仮想スレッドも、入出力などで待つときに席を譲るしくみなので、計算を続ける処理は席を空けません。
どちらも、重い計算を別のスレッドに分ければ避けられます。Elixirでは、その使い分けを意識せずに済みます。

ただし、合計の計算が速くなるわけではありません。
全員に順番が回るので応答が保たれる、というのがこのしくみの利点です。

## メモリは何が分かれ、何が共有されるのか

ここまで「メモリを共有しない」と説明してきました。
もう少し正確に見ておきましょう。

```mermaid
flowchart LR
  subgraph A["プロセスA"]
    A1["ヒープ<br>リスト、マップ、構造体"]
    A2["メールボックス"]
  end
  subgraph B["プロセスB"]
    B1["ヒープ<br>リスト、マップ、構造体"]
    B2["メールボックス"]
  end
  subgraph G["VM全体で共有"]
    G1["65バイト以上のバイナリ"]
    G2["アトム、読み込んだコード"]
  end
  A1 -- "コピーして送る" --> B2
  A1 -. "参照" .-> G1
  B1 -. "参照" .-> G1
```

図の題名：プロセスごとに分かれるメモリと、共有されるメモリ

リストやマップ、構造体は、それぞれのプロセスのヒープに置かれます。
手紙で送ると、中身がコピーされます。

ヒープが分かれているので、ガベージコレクションもプロセスごとに行われます。
あるプロセスの回収中に、ほかのプロセスを止める必要は、原則としてありません。
短い仕事を終えたプロセスのメモリは、プロセスごとまとめて返されます。

例外もあります。65バイト以上のバイナリは共有の領域に置かれ、手紙では参照だけが渡ります。
長い文字列を送っても、中身はコピーされません。

コピーで気をつけたいのは、プロセスに渡す関数です。

<span class="listing-number">**サンプルコード9-6**　copied_state.exs</span>

```elixir
defmodule Memory do
  # 関数を渡してプロセスを作り、使っているメモリを調べる
  def of(fun) do
    pid = spawn(fun)
    Process.sleep(50)
    {:memory, bytes} = Process.info(pid, :memory)
    Process.exit(pid, :kill)
    "#{div(bytes, 1024)}KB"
  end

  def hold(value) do
    Process.sleep(:infinity)
    value
  end
end

poll = %{title: "昼食", voters: Enum.to_list(1..100_000)}

IO.puts("pollを使う: #{Memory.of(fn -> Memory.hold(poll.title) end)}")

title = poll.title
IO.puts("titleを使う: #{Memory.of(fn -> Memory.hold(title) end)}")
```

実行結果：

```
pollを使う: 2486KB
titleを使う: 2KB
```

使ったのは`title`だけなのに、1つ目は`poll`全体がコピーされました。
関数は、中で使う変数を丸ごと抱えて渡されます。
必要な値だけを先に取り出してから渡しましょう。

## QuickPollを育てる

第6章で作った投票の関数を、プロセスに載せます。
`Poll`モジュールは1行も変えません。

<span class="listing-number">**サンプルコード9-7**　poll_process.exs</span>

```elixir
Code.require_file("../../quickpoll/lib/poll.exs", __DIR__)

defmodule PollProcess do
  def start(poll), do: spawn(fn -> loop(poll) end)

  def vote(pid, voter, option), do: ask(pid, {:vote, voter, option})
  def results(pid), do: ask(pid, :results)

  defp ask(pid, request) do
    ref = make_ref()
    send(pid, {self(), ref, request})

    receive do
      {^ref, reply} -> reply
    after
      1000 -> {:error, :timeout}
    end
  end

  defp loop(poll) do
    receive do
      {from, ref, request} ->
        {reply, poll} = handle(request, poll)
        send(from, {ref, reply})
        loop(poll)
    end
  end

  # 決まりは Poll に任せ、返事と次の状態だけを決める
  defp handle({:vote, voter, option}, poll) do
    case Poll.vote(poll, voter, option) do
      {:ok, new_poll} -> {:ok, new_poll}
      {:error, reason} -> {{:error, reason}, poll}
    end
  end

  defp handle(:results, poll), do: {Poll.results(poll), poll}
end

{:ok, poll} = Poll.new("昼食", ["カレー", "寿司"])
pid = PollProcess.start(poll)

IO.inspect(PollProcess.vote(pid, "花子", "カレー"), label: "花子")
IO.inspect(PollProcess.vote(pid, "太郎", "ラーメン"), label: "太郎")
IO.inspect(PollProcess.results(pid), label: "結果")

Process.exit(pid, :kill)
IO.inspect(PollProcess.results(pid), label: "落ちたあと")
```

実行結果：

```
花子: :ok
太郎: {:error, :unknown_option}
結果: [{"カレー", 1}, {"寿司", 0}]
落ちたあと: {:error, :timeout}
```

`PollProcess`が受け持つのは、手紙を受け取り、返事をし、次の状態に進むことだけです。
投票の決まりは、これまでどおり`Poll`の関数にあります。

このプログラムには、まだ弱点があります。

- 相手が落ちていても、1秒待って`:timeout`になるだけで、理由がわからない
- 落ちたプロセスを、誰も立て直さない
- 知らない形の手紙が届くと、取り出されずにたまり続ける
- 待ち受けの繰り返しや返事の処理を、状態を持つプロセスごとに書くことになる

次の章から、これらを順に解決します。

## 本章のまとめ

本章では、3つの関数だけで、状態を持つプロセスを作りました。

- 状態は1つのプロセスが持ち、手紙を1通ずつ処理する
- メモリの同時書き換えは起こらないが、手紙を分けると順番の競合は起こる
- リストやマップはコピーされ、大きなバイナリは共有される

## 章末演習

本章の演習課題は、GitHubリポジトリに用意しています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/exercises/chapter09/`</span>。
実際に手を動かしてコードを確認しながら理解を深めてください。

### 次のステップ

手作りのプロセスを、OTPが用意する定番の形に置き換えます。
基礎課題が完了したら、次の章に進みましょう。
