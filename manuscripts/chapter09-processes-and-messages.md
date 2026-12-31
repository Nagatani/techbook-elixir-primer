# <b>9章</b> <span>プロセスとメッセージ</span><small>共有しない並行処理</small>

## 本章の学習目標

- `spawn`・`send`・`receive`でプロセスを動かせる
- ロックを使わずに状態を守る方法と、それでも残る競合を説明できる
- プロセスのメモリで、何が分かれ、何が共有されるかを説明できる

## ロックを使わずに、どう守るのか

複数のスレッドが同じ変数を書き換えるプログラムでは、ロックが欠かせません。
どこかで1つ書き忘れると、めったに起こらず、再現も難しい不具合になります。

Elixirには、書き換えられる共有変数がありません。
変わっていく状態は1つのプロセスが持ち、ほかのプロセスは、その持ち主に依頼を送ります。
同じ書類を全員で直接書き換えるのをやめて、担当者に頼むことにする、というわけです。

本章では、このしくみを`spawn`、`send`、`receive`の3つだけで組み立てます。
実際の開発では、次の章で学ぶGenServerを使うので、同じコードを自分で書くことはほとんどありません。
それでも一度書いておくと、便利な部品が何をしてくれるのか、うまく動かないときにどこを疑えばよいのかがわかります。

## プロセスを起動する

`spawn/1`に関数を渡すと、新しいプロセスがその関数を実行します。
`self()`は、いま動いているプロセス自身の宛先を返します。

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

`#PID<...>`は、プロセスの宛先を表す値です。PIDと呼びます。番号は実行するたびに変わります。
最初の行は、このスクリプト自体を動かしているプロセスのものです。Elixirのコードは、IExでもスクリプトでも、必ずどれかのプロセスのなかで動いています。

2つ目のプロセスは、表示を終えるとすぐにいなくなりました。
渡した関数が終わると、プロセスも終わります。閉じる処理や片付ける処理を書く必要はありません。

3つ目のプロセスは、眠らせたまま残し、使っているメモリを調べました。起動した直後は3KBほどです。
OSのスレッドは、1つにつき1MBほどのスタックを確保する設定が一般的なので、けた違いに小さいことがわかります。

第1章で見たとおり、軽さはJavaの仮想スレッドも同じくらいです。
Erlang VMのプロセスを特徴付けているのは、これから見ていく3つの性質です。

- メモリが、プロセスごとに分かれている
- 計算を続けるプロセスがあっても、ほかのプロセスに順番が回る
- 1つが落ちたことを、ほかのプロセスが知って対処できる（第11章）

## メッセージを送り、待ち受ける

プロセスは、それぞれ1つのメールボックスを持ちます。郵便受けのようなものです。
`send/2`は、相手のメールボックスに**メッセージ**（手紙）を入れます。`receive`は、自分のメールボックスからメッセージを取り出します。

メッセージにできるのは、Elixirのあらゆる値です。
慣習として、`{:vote, "カレー"}`のように、種類を表すアトムを先頭に置いたタプルを使います。

次の例では、わかりやすいように、自分自身にメッセージを3通送ります。

<span class="listing-number">**サンプルコード9-2**　mailbox.exs</span>

```elixir
send(self(), {:log, "起動しました"})
send(self(), {:vote, "カレー"})
send(self(), {:vote, "寿司"})

receive do
  {:vote, option} -> IO.puts("最初の票: #{option}")
end

IO.inspect(Process.info(self(), :messages), label: "残ったメッセージ")

receive do
  {:close, reason} -> IO.puts("締切: #{reason}")
after
  100 -> IO.puts("100ミリ秒待っても、締切の知らせは来ない")
end
```

実行結果：

```
最初の票: カレー
残ったメッセージ: {:messages, [log: "起動しました", vote: "寿司"]}
100ミリ秒待っても、締切の知らせは来ない
```

いちばん古いメッセージは`{:log, ...}`ですが、最初の`receive`は、それを飛ばして`{:vote, "カレー"}`を取り出しました。
`receive`は、メールボックスを古い順に調べ、書いてあるパターンに合った最初の1通を取り出します。`case`が1つの値をパターンと照らし合わせるのに対し、`receive`は届いているメッセージを順に照らし合わせる、と考えてください。

合わなかったメッセージは、捨てられずに残ります。
`{:log, "起動しました"}`を受け取る`receive`がどこにもなければ、プロセスが終わるまで残り続けます。
長く動くプロセスで受け取り忘れがあると、メールボックスが少しずつ膨らんでいきます。

合うメッセージがなければ、`receive`は届くまで待ちます。待っている間、CPUは使いません。
`after`を書くと、待つ時間の上限をミリ秒で決められます。書かなければ、いつまでも待ち続けます。

### 送っただけでは、何もわからない

`send/2`は、メッセージを入れたらすぐに戻ります。
相手が処理したかどうかも、そもそも相手が生きているかどうかもわかりません。すでに終わったPIDに送っても、エラーにはなりません。

メソッドの呼び出しは、相手の処理が終わるまで待ち、戻り値か例外を受け取ります。
`send/2`は投函するだけです。結果を知りたければ、相手から返事を送ってもらう決まりを、自分たちで作る必要があります。

順番については、1つだけ約束があります。
同じプロセスから同じプロセスへ送ったメッセージは、送った順に届きます。別々のプロセスから送ったものが、どの順に届くかは決まっていません。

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

`loop/1`の引数`count`が、このプロセスの状態です。
`{:add, 2}`を受け取ると、`loop(count + 2)`を呼びます。`count`を書き換えたのではなく、新しい値で待ち受けをやり直しました。
第5章で見たとおり、最後に自分を呼ぶ形ならスタックは積み上がりません。何日でも動き続けられます。


届いたメッセージごとに、`count`の移り変わりを追ってみます。

| 届いたメッセージ | 受け取ったときの`count` | 送る返事 | 次に呼ぶ関数 |
|---|---|---|---|
| `{:add, 1}` | `0` | なし | `loop(1)` |
| `{:add, 2}` | `1` | なし | `loop(3)` |
| `{:value, from, ref}` | `3` | `{ref, 3}` | `loop(3)` |

右端のかっこのなかが、1つ下の行の`count`になります。
状態は、どこかの変数に置いてあるのではなく、関数から関数へ手渡されています。第5章の`do_sum/2`の`acc`と、同じしくみです。違うのは、次の値が、リストではなくメールボックスから来ることです。

### `loop`を呼び忘れると

`:value`の節では、返事を送ったあとに、同じ`count`で`loop/1`を呼んでいます。状態が変わらないのに、必要でしょうか。
この1行を消して、合計を2回続けて尋ねると、次のようになります。

```
{:ok, 3}
{:error, :timeout}
```

1回目には答えましたが、2回目には答えません。
返事を送ったところで関数の最後に着き、プロセスが終わったからです。「待ち続ける」ことも、自分で書かなければ起こりません。
終わったPIDに送っても、エラーにはならないので、頼んだ側には時間切れとしか見えません。自分で書くと間違えやすいところです。

### 返事を取り違えない工夫


返事をもらう側の`value/1`にも、工夫があります。
`self()`を送るのは、返事の宛先を伝えるためです。
あわせて送る`ref`は、`make_ref/0`で作った、ほかと重ならない目印です。返事にも同じ目印を付けてもらい、`{^ref, count}`で待ちます。第3章で見た`^`で、「この目印と同じもの」だけに絞っているわけです。
これで、メールボックスにほかの数字やメッセージが届いていても、返事を取り違えません。

使う側は、`Counter.add/2`と`Counter.value/1`を呼ぶだけです。
メッセージの形は、モジュールのなかに隠れています。あとで形を変えても、使う側は直さずに済みます。

## ロックがいらない理由

同時に書き換えられる場面で、比べてみましょう。まず、変数を共有する書き方です。

※ここではJavaで表現しますが、スレッドが変数を共有する言語なら、同じことが起こります。

<span class="listing-number">**サンプルコード9-4**　SharedCounter.java</span>

```java
class Counter {
    int plain = 0;
    final AtomicInteger atomic = new AtomicInteger();
}

void main() {
    var counter = new Counter();
    // 1000個の仮想スレッドが、それぞれ1000回ずつ足す
    try (var executor = Executors.newVirtualThreadPerTaskExecutor()) {
        for (int i = 0; i < 1000; i++) {
            executor.submit(() -> {
                for (int j = 0; j < 1000; j++) {
                    counter.plain++;
                    counter.atomic.incrementAndGet();
                }
            });
        }
    } // すべての仕事が終わるまで待つ
    IO.println("守った合計: " + counter.atomic.get());
    IO.println("失われたか: " + (counter.plain < 1_000_000));
}
```

実行結果：

```
守った合計: 1000000
失われたか: true
```

`plain++`は1つの操作に見えますが、実際には「読む」「足す」「書く」の3つに分かれています。
2つのスレッドが同じ値を読むと、2回足したのに1しか増えません。合計は100万に届きませんでした。どのくらい足りなくなるかは、実行するたびに変わります。

`AtomicInteger`のほうは、正しく数えています。Javaにも守る方法はあり、`synchronized`やロックも使えます。
ただし、守らなくてもコンパイルは通り、少ない人数で試しているうちは、たいてい正しく動いてしまいます。

次は、プロセスに頼む書き方です。

<span class="listing-number">**サンプルコード9-4**　many_senders.exs</span>

```elixir
defmodule Counter do
  def start(count), do: spawn(fn -> loop(count) end)

  defp loop(count) do
    receive do
      {:add, n} ->
        loop(count + n)

      {:value, from} ->
        send(from, {:count, count})
        loop(count)
    end
  end
end

counter = Counter.start(0)

# 1000個のプロセスが、それぞれ1000回ずつ頼む
1..1000
|> Enum.map(fn _ ->
  Task.async(fn -> for _ <- 1..1000, do: send(counter, {:add, 1}) end)
end)
|> Task.await_many()

send(counter, {:value, self()})

receive do
  {:count, count} -> IO.puts("合計: #{count}")
end
```

実行結果：

```
合計: 1000000
```

`Task.async/1`は、関数を別のプロセスで動かす道具です。`Task.await_many/1`で、すべての完了を待ちます。くわしくは第13章で扱います。

1,000個のプロセスから、合わせて100万通を送りました。合計は、守る工夫をしなくても正しくなります。
`count`に触れるのは、`loop/1`を実行している1つのプロセスだけです。何通届いていても、1通を処理し終えてから次の1通を取り出します。
2つの処理が同時に値を書き換えることは、起こりようがありません。ロックが要らないのは、このためです。

代わりに、すべての依頼が1列に並びます。
担当者が1人なので、処理が追い付かなければ列が伸びます。この弱点は、第10章で実際に測ります。

### それでも残る競合

では、競合の心配はもうないのでしょうか。
在庫が1個の商品を、2人が同時に買う場面で確かめます。まず、在庫を持つプロセスです。

<span class="listing-number">**サンプルコード9-5**　stock.ex</span>

```elixir
defmodule Stock do
  def start(count), do: spawn(fn -> loop(count) end)

  def ask(pid, request) do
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
```

`ask/2`は、目印を付けて依頼を送り、返事を待つ関数です。先ほどの`value/1`を、どんな依頼にも使えるようにしました。
`handle/2`は、依頼と今の在庫から、返事と次の在庫を組にして返します。メッセージのやり取りと、在庫の計算が分かれている点に注目してください。

買い方は2通り用意します。
1つ目は、残りを確かめる`:left`と、1個減らす`:take`を順に頼みます。2つ目は、`:buy`だけを頼みます。
先に結果を予想してみてください。

<span class="listing-number">**サンプルコード9-5**　split_request.exs</span>

```elixir
Code.require_file("stock.ex", __DIR__)

both = fn work ->
  # 2人が同時に買い、両方の結果を待つ
  [Task.async(work), Task.async(work)]
  |> Task.await_many()
  |> Enum.sort()
end

stock = Stock.start(1)

IO.inspect(
  both.(fn ->
    left = Stock.ask(stock, :left)
    # 確認してから買うまでの、わずかな時間
    Process.sleep(10)
    if left > 0, do: Stock.ask(stock, :take), else: :sold_out
  end),
  label: "2通に分ける"
)

IO.puts("残り: #{Stock.ask(stock, :left)}")

stock = Stock.start(1)
IO.inspect(both.(fn -> Stock.ask(stock, :buy) end), label: "1通にまとめる")
IO.puts("残り: #{Stock.ask(stock, :left)}")
```

実行結果：

```
2通に分ける: [:ok, :ok]
残り: -1
1通にまとめる: [:ok, :sold_out]
残り: 0
```

2通に分けた買い方では、1個しかない商品が2人に売れ、在庫が`-1`になりました。
2人とも、相手が買う前に残りを確かめたからです。
メッセージは1通ずつ正しく処理されています。しかし、`:left`と`:take`の間に、別の人のメッセージが割り込みました。

`:buy`は、確認と更新を1通で頼みます。
途中に割り込まれないので、2人目は`:sold_out`を受け取ります。

なくなるのは、メモリの同時書き換えです。順番の競合は残ります。
データベースのトランザクションと同じように考えるとよいでしょう。
ロックやトランザクションで囲んでいた範囲を、1通のメッセージにまとめる、と覚えてください。

## スケジューラーが公平に動かす

第1章では、終わらない計算をしているプロセスがあっても、新しい仕事がすぐに終わることを確かめました。
そのしくみを、もう少しくわしく見ておきます。

Erlang VMは、起動するときに、CPUコアと同じ数の**スケジューラー**を用意します。スケジューラーは、それぞれがOSのスレッドとして動き、待っているプロセスを順番に実行します。
何万個ものプロセスを、コアの数だけのスケジューラーが分担して動かしているわけです。

スケジューラーは、関数の呼び出しなどを1つ単位の仕事として数えています。この単位を**リダクション**と呼びます。
1つのプロセスが4,000ほどのリダクションを使うと、計算の途中でも順番を譲らせ、次のプロセスに移ります。
プロセスのほうは、譲るためのコードを書きません。

| 方式 | 順番を譲るとき | 計算を続けると |
|---|---|---|
| イベントループ（JavaScriptなど） | 処理が終わるか、`await`で待つとき | 同じループの処理がすべて待つ |
| 仮想スレッド（Java 25） | 入出力やロックなどで待つとき | 土台のスレッドを1つふさぐ |
| Erlang VMのプロセス | 一定の仕事量ごと | ほかのプロセスにも順番が回る |

全員に順番が回っても、合計の計算が速くなるわけではありません。
計算の途中で切り替える手間がかかるぶん、1つの計算を終わらせる速さでは不利になります。
速さよりも、応答が止まらないことを選んだしくみです。

例外は、C言語などで書かれた関数（NIF）を呼んだときです。
画像処理や暗号などのライブラリには、内側でNIFを使うものがあります。NIFのなかではリダクションが数えられないので、長くかかる処理がそのまま書かれていると、スケジューラーを1つふさぎます。
行儀のよいライブラリは、時間のかかる処理を専用のスレッドで動かします。導入するときに、文書で確かめておくとよいでしょう。

## メモリは何が分かれ、何が共有されるのか

ここまで「メモリを共有しない」と説明してきました。
もう少し正確に見ておきましょう。

<figure>
<img src="images/diagrams/chapter09-process-memory.svg" alt="プロセスAとプロセスBは、それぞれヒープとメールボックスを持つ。メッセージは、Aのヒープからコピーされて、Bのメールボックスに届く。65バイト以上のバイナリ、アトム、読み込んだコードは、VM全体で共有される">
<figcaption>プロセスごとに分かれるメモリと、共有されるメモリ</figcaption>
</figure>

リストやマップ、構造体は、それぞれのプロセスのヒープに置かれます。
メッセージで送ると、中身がコピーされます。受け取った側が何をしても、送った側の値には影響しません。

ヒープが分かれているので、ガベージコレクションもプロセスごとに行われます。
あるプロセスの回収中に、ほかのプロセスを止める必要は、原則としてありません。
短い仕事を終えたプロセスのメモリは、プロセスごとまとめて返されます。回収の処理すら要りません。
全体のメモリが大きくなっても、応答が一斉に止まる時間が生まれにくいのは、このためです。

例外もあります。65バイト以上のバイナリは共有の領域に置かれ、メッセージでは参照だけが渡ります。
長い文字列や画像のデータを送っても、中身はコピーされません。バイナリも書き換えられない値なので、共有しても競合は起こりません。

### 知らないうちに、大きなデータをコピーする

コピーで気をつけたいのは、プロセスに渡す関数です。
次の例では、10万人分の情報を持つ投票から、題名だけを使うプロセスを、2通りの書き方で起動します。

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

どちらも、使うのは題名だけです。それなのに、1つ目のプロセスは2MBを超えるメモリを使いました。
第4章で見たとおり、無名関数は、外側の変数を抱えて持ち運びます。
`poll.title`と書くと、関数が抱えるのは`poll`です。別のプロセスに渡すときに、投票者の一覧も含めて、丸ごとコピーされました。

2つ目は、先に`title`だけを取り出しています。関数が抱えるのは、短い文字列1つです。
プロセスに渡す関数では、必要な値だけを先に取り出しておきましょう。

## QuickPollを育てる

第7章で作った`Poll`を、プロセスに載せます。
同じフォルダーに`poll.ex`として置き、中身は1行も変えません。`Code.require_file/2`は、別のファイルのコードを読み込む関数です。

<span class="listing-number">**サンプルコード9-7**　poll_process.exs</span>

```elixir
# 第7章で作ったPollモジュールを、変えずに読み込む
Code.require_file("poll.ex", __DIR__)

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

`PollProcess`が受け持つのは、メッセージを受け取り、返事をし、次の状態に進むことだけです。
誰が何に投票できるかという決まりは、これまでどおり`Poll`の関数にあります。
太郎が選択肢にない「ラーメン」に投票したときも、断ったのは`Poll.vote/3`です。`PollProcess`は、その答えを運んだだけでした。

この分け方には、実用的な利点があります。
決まりを確かめるときは、プロセスを起動せずに`Poll`の関数だけを試せます。反対に、待ち受けのしくみを次の章でGenServerに取り替えても、`Poll`には影響しません。

最後に、プロセスを強制終了させてから、結果を尋ねました。
このプログラムには、まだ弱点があります。

- 相手が落ちていても、1秒待って`:timeout`になるだけで、理由がわからない
- 落ちたプロセスを、誰も立て直さない
- 知らない形のメッセージが届くと、取り出されずにたまり続ける
- 待ち受けの繰り返しや返事の処理を、状態を持つプロセスごとに書くことになる

次の章から、これらを順に解決します。

## つまずきやすいところ

`spawn/1`に渡した関数は、書いてある場所と、動く場所が違います。
この違いを忘れると、次のような間違いが起こります。

<span class="listing-number">**サンプルコード9-8**　whose_self.exs</span>

```elixir
receive_answer = fn label ->
  receive do
    {:answer, value} -> IO.puts("#{label}: #{value}が届いた")
  after
    100 -> IO.puts("#{label}: 何も届かない")
  end
end

# 新しいプロセスのなかの self() は、新しいプロセス自身を指す
spawn(fn -> send(self(), {:answer, 42}) end)
receive_answer.("なかで self() を呼ぶ")

# 先に自分の宛先を取り出し、関数に覚えさせる
parent = self()
spawn(fn -> send(parent, {:answer, 42}) end)
receive_answer.("外で取り出しておく")
```

実行結果：

```
なかで self() を呼ぶ: 何も届かない
外で取り出しておく: 42が届いた
```

1つ目は、親に答えを送ったつもりのコードです。
しかし、`self()`は**その行を実行しているプロセス**の宛先を返します。`fn`のなかの行を実行するのは、新しいプロセスです。自分で自分に手紙を出し、そのまま終わってしまいました。

2つ目は、`spawn/1`を呼ぶ前に、`parent = self()`で宛先を取り出しています。
この行を実行するのは、もとのプロセスです。関数は、作られた時点の`parent`の値を覚えているので、答えは正しく届きます。

プロセスのコードを読むときは、1行ごとに「これは、どのプロセスが実行しているのか」と考えてください。
紙に縦線を2本引き、左に親、右に子の仕事を書き分けると、すぐに見分けられるようになります。次の章のGenServerでも、同じ考え方を使います。

### 動かしたのに、何も表示されない

スクリプトの最後の行で`spawn/1`を呼ぶと、結果が表示されないことがあります。
スクリプトを実行しているプロセスが最後の行まで進むと、ほかのプロセスが仕事の途中でも、Erlang VM全体が終わるからです。
`receive`で返事を待つか、第13章の`Task.await/1`を使って、終わりを待ちます。`Process.sleep/1`で待つ方法は、試すときだけにしましょう。

## 本章のまとめ

本章では、3つの関数だけで、状態を持つプロセスを作りました。

- 状態は1つのプロセスが持ち、メッセージを1通ずつ処理する
- メモリの同時書き換えは起こらないが、依頼を2通に分けると、順番の競合は起こる
- スケジューラーは、一定の仕事量ごとにプロセスを切り替える
- リストやマップはコピーされ、大きなバイナリは共有される
- `self()`は、その行を実行しているプロセスの宛先を返す

## 章末演習

本章の演習課題は、GitHubリポジトリに用意しています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/exercises/chapter09/`</span>。
実際に手を動かしてコードを確認しながら理解を深めてください。

### 次のステップ

手作りのプロセスを、OTPが用意する定番の形に置き換えます。
基礎課題が完了したら、次の章に進みましょう。
