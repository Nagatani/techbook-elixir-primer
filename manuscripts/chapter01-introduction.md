# <b>1章</b> <span>ElixirとErlang VM</span><small>なぜ、いまElixirを学ぶのか</small>

## 本章の学習目標

- Elixir・Erlang・Erlang VMの関係を説明できる
- Erlang VMが得意とすることと、不得意なことを説明できる
- Elixirのスクリプトを実行し、多数のプロセス、止まらない応答、自動復旧を体験する

## Elixirはどんな言語か

Elixirは、Erlang VM（BEAMとも呼ばれる）で動く関数型のプログラミング言語です。
土台のErlangは、電話の交換機のように止められないシステムを作るために生まれました。
たくさんの接続を同時に扱い、一部が故障しても全体は動き続ける。その要求に応えるしくみが、言語と実行環境の両方に組み込まれています。

Elixirは、この実行環境とOTPと呼ばれるライブラリ群をそのまま使いながら、読みやすい構文と現代的な開発ツールを加えた言語です。
本書ではElixir 1.20とErlang/OTP 29を使います。
導入の手順は、付録A「開発環境の構築」を参照してください<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/appendix/environment-setup/`</span>。

本書は、ほかの言語でプログラムを書いた経験がある人に向けて書いています。
変数や条件分岐とは何かという説明は省き、これまでの習慣がそのまま通用する部分と、切り替えが必要な部分を示しながら進みます。
知っている言語の書き方がElixirでどうなるかをすぐに調べたいときは、付録B「他言語との対応表」が役立ちます<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/appendix/language-comparison/`</span>。

## 最初のプログラムを実行する

環境が整っているかを確かめるため、バージョンを表示するスクリプトを実行します。

<span class="listing-number">**サンプルコード1-1**　hello.exs</span>

```elixir
otp = System.otp_release()
IO.puts("Hello, Elixir #{System.version()} on Erlang/OTP #{otp}!")
```

本書のサンプルコードは、GitHubリポジトリにすべて置いてあります。
リポジトリを手元に置き、ターミナルで次のように実行します。

```bash
git clone https://github.com/Nagatani/techbook-elixir-primer.git
cd techbook-elixir-primer/sample-code/chapter01/01-01
elixir hello.exs
```

実行結果：

```
Hello, Elixir 1.20.5 on Erlang/OTP 29!
```

`IO.puts`は、文字列を画面に出して改行する関数です。
`#{}`のなかに式を書くと、その結果が文字列に埋め込まれます。
コンパイルの手順も、`main`のような決まった入り口もありません。ファイルのうえから順に実行されます。

エラーが出た場合は、付録C「Elixirのよくあるエラーと対処法」も確認してください<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/appendix/common-errors/`</span>。

### サンプルコードの動かし方

以降のサンプルも、動かし方は同じです。ここでまとめておき、本文では繰り返しません。

| したいこと | 方法 |
|---|---|
| サンプルコードを探す | 番号のとおりのフォルダーを開く。サンプルコード3-2なら`sample-code/chapter03/03-02/` |
| `.exs`を実行する | そのフォルダーで`elixir ファイル名` |
| 実行したあと、続きを対話で試す | `iex ファイル名`。終了は`Ctrl`+`C`を2回 |
| `mix.exs`のあるフォルダーを動かす | `mix test`や`iex -S mix`。第2章で説明する |
| `.java`を実行する | そのフォルダーで`java ファイル名`。Java 25以降が必要 |

Javaのコードは、読むだけでも本書を進められます。Javaをインストールする必要はありません。

コードの下の「実行結果」は、実際に動かした出力です。
時間、メモリの量、`#PID<...>`のような番号は、実行するたびに変わります。
読むだけで済ませず、数字や文字列を1か所変えて動かしてみてください。予想と違う結果が出たところが、学びどころです。

## 10万個のプロセスを動かす

Erlang VMの特徴を、まず体験してみましょう。
次のスクリプトは、10万個のプロセスを起動し、それぞれから届いたメッセージを合計します。
文法の詳細は、まだ理解できなくても構いません。

<span class="listing-number">**サンプルコード1-2**　many_processes.exs</span>

```elixir
count = 100_000
parent = self()

{time, total} =
  :timer.tc(fn ->
    # 10万個のプロセスを起動し、それぞれが自分の番号を2倍にして送り返す
    for n <- 1..count do
      spawn(fn -> send(parent, {:result, n * 2}) end)
    end

    # 届いたメッセージを10万回受け取り、合計する
    Enum.reduce(1..count, 0, fn _, sum ->
      receive do
        {:result, value} -> sum + value
      end
    end)
  end)

IO.puts("プロセス数: #{count}")
IO.puts("合計: #{total}")
IO.puts("時間: #{div(time, 1000)}ミリ秒")
```

実行結果：

```
プロセス数: 100000
合計: 10000100000
時間: 132ミリ秒
```

時間は環境によって変わりますが、一般的なノートPCなら1秒もかからずに終わります。
ここでのプロセスは、OSのプロセスでもスレッドでもなく、Erlang VMが管理するとても軽い実行の単位です。

コードの読みどころは、3つだけです。

- `spawn`が、新しいプロセスを起動する
- `send`が、相手のプロセスにメッセージを送る
- `receive`が、届いたメッセージを1つ受け取る

プロセス同士はメモリを共有せず、メッセージだけでやり取りします。
10万個のプロセスは、合計に自分で足すのではなく、結果を親のプロセスに送りました。合計を計算するのは、親だけです。
そのため、このコードにはロックがひとつも出てきません。

ただし、軽さだけなら、いまは珍しくありません。同じ計算を、別の言語でも書いてみます。

※ここではJavaで表現しますが、GoやKotlinなどにも、軽い並行処理のしくみがあります。文法の細部は気にせず、流れだけを追ってください。

<span class="listing-number">**サンプルコード1-2**　ManyThreads.java</span>

```java
void main() throws InterruptedException {
    int count = 100_000;
    var total = new AtomicLong();
    var threads = new ArrayList<Thread>();
    long start = System.nanoTime();

    // 10万個の仮想スレッドが、共有の合計に値を足す
    for (int i = 1; i <= count; i++) {
        long n = i;
        var t = Thread.startVirtualThread(() -> total.addAndGet(n * 2));
        threads.add(t);
    }
    for (var thread : threads) thread.join();

    long time = (System.nanoTime() - start) / 1_000_000;
    IO.println("合計: " + total.get());
    IO.println("時間: " + time + "ミリ秒");
}
```

実行結果：

```
合計: 10000100000
時間: 90ミリ秒
```

Java 25の仮想スレッドも、10万個を簡単に起動できました。
時間は同じくらいです。この短いプログラムの差で、言語の速さは比べられません。

見比べてほしいのは、合計の求め方です。
Javaでは、10万個のスレッドが、1つの`total`を直接書き換えます。普通の`long`では、同時の書き換えで値が失われるため、`AtomicLong`という専用の部品を使いました。
どこが共有されているかを見つけ、守る方法を選ぶのは、書く人の責任です。
Elixirには、そもそも共有して書き換えられる変数がありません。

それでも、軽さだけでErlang VMを選ぶ理由にはなりません。
理由は、その先にあります。あと2つのプログラムで確かめましょう。

## 計算を続けても、応答が止まらない

次のスクリプトは、終わらない計算をするプロセスを、CPUコアの2倍の数だけ起動します。
CPUを使い切った状態で、新しい仕事を1つ頼みます。どのくらい待たされるでしょうか。

<span class="listing-number">**サンプルコード1-3**　fair.exs</span>

```elixir
defmodule Busy do
  # 何も待たずに、計算だけを続ける
  def loop(n), do: loop(n + 1)
end

cores = System.schedulers_online()
for _ <- 1..(cores * 2), do: spawn(fn -> Busy.loop(0) end)
Process.sleep(100)

parent = self()

{time, :pong} =
  :timer.tc(fn ->
    spawn(fn -> send(parent, :pong) end)

    receive do
      :pong -> :pong
    end
  end)

IO.puts("終わらない計算: #{cores * 2}個")
IO.puts("新しい仕事の応答: #{time}マイクロ秒")
```

実行結果：

```
終わらない計算: 16個
新しい仕事の応答: 47マイクロ秒
```

新しい仕事は、すぐに終わりました。
Erlang VMはプロセスごとに仕事の量を数えていて、決まった量を使い切ると、計算の途中でも次のプロセスに切り替えます。

当たり前のことに見えるでしょうか。同じ状況を、仮想スレッドで作ってみます。

<span class="listing-number">**サンプルコード1-3**　Fair.java</span>

```java
void main() throws InterruptedException {
    int cores = Runtime.getRuntime().availableProcessors();

    // 何も待たずに、計算だけを続ける仮想スレッド
    for (int i = 0; i < cores * 2; i++) {
        Thread.startVirtualThread(() -> {
            long n = 0;
            while (true) n++;
        });
    }
    Thread.sleep(100);

    // 新しい仕事を1つ頼み、1秒だけ待つ
    var pong = new CountDownLatch(1);
    Thread.startVirtualThread(pong::countDown);
    boolean done = pong.await(1, TimeUnit.SECONDS);
    IO.println(done ? "応答があった" : "1秒待っても、応答がない");
}
```

実行結果：

```
1秒待っても、応答がない
```

新しい仕事は、1秒待っても始まりませんでした。
仮想スレッドは、入出力などを待つときに、次の仮想スレッドへ順番を譲ります。計算だけを続ける仕事は、譲る機会がありません。すべてのCPUコアがふさがり、新しい仕事の番が回ってこないのです。
JavaScriptのように、イベントループで動く言語でも、同じことが起こります。

これは、Javaの欠陥ではありません。仮想スレッドは、待ち時間の多い仕事のためのものです。
重い計算には、OSのスレッドを使う普通のスレッドプールを選ぶのが、正しい使い方です。
ただ、その使い分けは書く人が判断しなければなりません。分け忘れた1つの処理が、関係のない利用者の応答まで止めることがあります。

Elixirでは、その工夫をしなくても、1つの重い処理が全体の応答を止めることは、めったにありません。
しくみと例外は、第9章で説明します。

## 落ちても立ち直るプログラム

最後の特徴は、失敗からの復旧です。
次のスクリプトでは、数を数えるプロセスをわざと強制終了させます。

<span class="listing-number">**サンプルコード1-4**　restart.exs</span>

```elixir
defmodule Counter do
  use Agent

  def start_link(_arg) do
    Agent.start_link(fn -> 0 end, name: __MODULE__)
  end

  def increment do
    Agent.get_and_update(__MODULE__, fn n -> {n + 1, n + 1} end)
  end
end

{:ok, _supervisor} =
  Supervisor.start_link([Counter], strategy: :one_for_one)

IO.puts("1回目: #{Counter.increment()}")
IO.puts("2回目: #{Counter.increment()}")

# カウンターのプロセスを強制的に終了させる
old_pid = Process.whereis(Counter)
Process.exit(old_pid, :kill)
Process.sleep(100)

new_pid = Process.whereis(Counter)
IO.puts("別のプロセスに置き換わった: #{old_pid != new_pid}")
IO.puts("再起動後: #{Counter.increment()}")
```

実行結果：

```
1回目: 1
2回目: 2
別のプロセスに置き換わった: true
再起動後: 1
```

プロセスを見張るスーパーバイザーが、終了に気付いて新しいプロセスを起動しました。
復旧のための`try`や`catch`は書いていません。

コードのなかの`Supervisor.start_link([Counter], ...)`が、「`Counter`を見張り、終わったら起動し直す」という指定です。
起動し直されたのは新しいプロセスなので、前とは別のものです。それでも、`Counter.increment()`という呼び出し方は変わりません。プロセスに名前を付けてあり、呼び出す側は、名前で相手を探すからです。

多くの言語では、異常終了したものを起動し直すのは、OSやコンテナーの管理ツールの仕事です。
その場合、起動し直す単位はアプリケーション全体になります。1人の利用者の処理で起きた問題のために、全員の接続が切れます。
Erlang VMでは、もっと小さな単位で、言語のなかのしくみとして行えます。

プロセスはメモリを分けて持っているので、1つが途中で壊れても、ほかのプロセスの変数が中途半端に書き換わることはありません。だから、落ちたものだけを捨てて、最初からやり直せます。

一方で、数えた値は1に戻っています。何を失ってよく、何を守るべきかは、設計する人が決めることです。この問題は第11章と第18章で取り上げます。

## Erlang VMの得意と不得意

Erlang VMが力を発揮するのは、多数の接続を同時に扱い、止まらずに動き続けることが求められるシステムです。
チャット、通知、リアルタイムの画面、IoT機器との通信などが当てはまります。
接続1つに1つのプロセスを割り当てれば、1人の問題がほかの人に広がらず、処理も1人分だけを考えて書けます。

反対に、1つの重い数値計算をできるだけ速く終わらせる用途では、CやRustなどに及びません。
公平に切り替えるしくみは応答を保つためのもので、計算そのものを速くはしません。
その場合は、計算の部分をほかの言語で書かれたライブラリに任せ、全体の調整をElixirが受け持つ構成が選ばれます。

## 本書で作るもの

本書では、リアルタイム投票アプリ「QuickPoll」を少しずつ育てます。
データの形と計算を関数で書き、プロセスに載せ、監視下に置き、最後にWebの画面とデータベースにつなぎます。
次の図は、完成形のプロセスの構成を簡略にしたものです。

<figure>
<img src="images/diagrams/chapter01-quickpoll-tree.svg" alt="QuickPollの監視ツリー。最上位のスーパーバイザーの下に、データベース接続、PubSub、投票を動的に管理するスーパーバイザー、Webの入り口が並ぶ。投票ごとに、専用の監視役とサーバーがある">
<figcaption>QuickPollの監視ツリー</figcaption>
</figure>

投票ごとに、専用の監視役とサーバーがあります。1つの投票で問題が起きても、ほかの投票は影響を受けません。
監視役まで分ける理由は、第12章で実際に失敗させて確かめます。
この構成を自分で設計できるようになることが、本書のゴールです。

本書ではログインの機能を作りません。完成したアプリをインターネットに公開するには、利用者の確認と権限の管理を加える必要があります。

## 本章のまとめ

本章では、ElixirとErlang VMの関係を確認し、3つの特徴を体験しました。

- とても軽いプロセスを、大量に動かせる
- 計算を続けるプロセスがあっても、ほかの応答が止まらない
- 落ちたプロセスを、監視役が新しく起動し直す

## 章末演習

本章の演習課題は、GitHubリポジトリに用意しています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/exercises/chapter01/`</span>。
実際に手を動かしてコードを確認しながら理解を深めてください。

### 次のステップ

次の章では、IExとMixを使った開発の進め方を学びます。
基礎課題が完了したら、次の章に進みましょう。
