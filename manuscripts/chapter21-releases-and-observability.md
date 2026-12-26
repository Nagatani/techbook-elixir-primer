# <b>21章</b> <span>リリースと観測</span><small>動いているシステムと対話する</small>

## 本章の学習目標

- `mix release`で配布できる形を作れる
- 実行時の設定と秘密の情報を分けて管理できる
- 動いているシステムを観測し、問題の原因を調べられる

## 動いているシステムで問題が起きたら、どうするのか

本番のシステムが遅くなったとき、多くの環境で最初に試すのは、再起動です。
遅かったときの状態は消え、原因はわからないまま、また同じことが起きるのを待つことになります。

Erlang VMは、電話の交換機のように、止められない機械のために育ちました。
そのため、動いているシステムに外からつなぎ、どのプロセスが何をしているのかを、止めずに調べる道具がそろっています。

本章では、QuickPollを公開できる形にまとめ、わざと詰まらせて、原因にたどり着くまでを体験します。

## リリースを作る

手元では、`mix phx.server`で動かしてきました。
本番の機械で同じことをするには、Elixir、Erlang、ソースコード、ライブラリをすべて入れて、コンパイルすることになります。

`mix release`は、動かすのに必要なものを、1つのフォルダーにまとめます。

```bash
MIX_ENV=prod mix release
_build/prod/rel/quick_poll/bin/quick_poll start
```

コンパイル済みのコードと、Erlang VMそのものが入っています。配る先の機械に、ElixirやErlangを入れておく必要はありません。
QuickPollでは、約40MBになりました。
ただし、OSとCPUの種類は、作った機械とそろえる必要があります。macOSで作ったものは、Linuxでは動きません。

まとめたものには、いくつかのコマンドが付いてきます。

| コマンド | できること |
|---|---|
| `start` | 起動する |
| `stop` | 順番に片付けて、終了する |
| `remote` | 動いているシステムに、IExでつなぐ |
| `rpc "式"` | 動いているシステムのなかで、式を1つ実行する |

`remote`と`rpc`は、前の章の、ノードの接続を使っています。

### 設定は、いつ読まれるのか

設定のファイルが2種類あることに、注意が必要です。

| ファイル | 読まれるとき | 書くもの |
|---|---|---|
| `config/config.exs`、`config/prod.exs` | コンパイルするとき | どの環境でも変わらない値 |
| `config/runtime.exs` | 起動するとき | 環境変数、秘密の値、接続先 |

`config.exs`に`System.get_env("DATABASE_PATH")`と書くと、**リリースを作った機械**の環境変数が読まれ、その値で固まります。
本番の機械で環境変数を変えても、何も起こりません。環境によって変わる値は、`runtime.exs`に書いてください。

<span class="listing-number">**サンプルコード21-1**　quick_poll/config/runtime.exs（抜粋）</span>

```elixir
  secret_key_base =
    System.get_env("SECRET_KEY_BASE") ||
      raise """
      environment variable SECRET_KEY_BASE is missing.
      You can generate one by calling: mix phx.gen.secret
      """
```

`SECRET_KEY_BASE`は、セッションの改ざんを防ぐ署名に使う、秘密の値です。
なければ起動をやめ、何が足りないのかを表示します。間違った設定のまま動き始めるより、すぐに落ちるほうが安全です。

コードのなかで環境を見分けたいときの、`Mix.env()`にも気を付けてください。
リリースには、Mixが入っていません。関数のなかに書くと、手元のテストは通り、本番でその行に来たときに初めて落ちます。
環境ごとに変えたいことは、設定に書いて`Application.get_env/3`で読みます。

## コンテナーで公開する

リリースを、Dockerのイメージに入れます。
1段目でリリースを作り、2段目には、動かすのに必要なものだけを写します。次は、2段目の部分です。

<span class="listing-number">**サンプルコード21-2**　quick_poll/Dockerfile（抜粋）</span>

```dockerfile
# 文字コードをUTF-8にする。決めないと、日本語の出力が崩れることがある
ENV LANG=C.UTF-8

WORKDIR /app
RUN mkdir /data && chown nobody /data
COPY --from=builder --chown=root:root /app/_build/prod/rel/quick_poll ./

# 実行中に書き込むのは /data と /tmp だけにする
ENV DATABASE_PATH=/data/quick_poll.db RELEASE_TMP=/tmp PHX_SERVER=true
VOLUME /data
USER nobody

# execの形で書き、終了の合図がErlang VMまで届くようにする
CMD ["/app/bin/quick_poll", "start"]
```

イメージを作り、起動してみましょう。

```bash
docker build -t quick-poll .
export SECRET_KEY_BASE=$(openssl rand -hex 48)
export RELEASE_COOKIE=$(openssl rand -hex 24)
docker run --rm --name quick-poll --cpus=1.5 --memory=256m \
  -p 127.0.0.1:4000:4000 -v quick-poll-data:/data \
  -e SECRET_KEY_BASE -e RELEASE_COOKIE -e PHX_HOST=localhost \
  quick-poll
```

`http://localhost:4000`で、同じ画面が開きます。
データベースは`/data`に置いたので、コンテナーを作り直しても、票は残ります。

実際に動かして見つけた注意点を、4つ挙げておきます。

- リリースを作ると、ノードの合言葉がファイルに書かれ、イメージに入る。`RELEASE_COOKIE`で、起動のたびに別の値を渡す
- メモリの制限を超えると、Erlang VMごと強制終了される。監視ツリーでは防げないので、余裕を持たせる
- CPUを`1.5`に制限すると、スケジューラーは1つになった。CPUの制限が、同時に進められる計算の数に影響する
- 表の変更は、起動するときに自動で実行される。台数を増やしたら、公開の前に1回だけ実行する手順に分ける

### 終わるときも、順番がある

新しいバージョンに入れ替えるとき、古いほうは、終了の合図を受け取ります。
途中の処理を片付けずに終わると、書きかけのデータや、返事のない依頼が残ります。

ほかの言語では、終わるときに動かす処理を登録しておく方法が、よく使われます。

※ここではJavaで表現しますが、終了の合図を受けて片付けをする考え方は、サーバーを書く言語に共通です。

<span class="listing-number">**サンプルコード21-3**　Shutdown.java</span>

```java
void main() {
    var database = "データベース";
    IO.println("開始: " + database);
    var web = "Web";
    IO.println("開始: " + web);

    // 終了の合図が届いたら、逆の順番で片付ける
    Runtime.getRuntime().addShutdownHook(new Thread(() -> {
        IO.println("終了: " + web);
        IO.println("終了: " + database);
    }));
}
```

実行結果：

```
開始: データベース
開始: Web
終了: Web
終了: データベース
```

データベースより先に、それを使うWebを止める。この順番は、書いた人が覚えておく必要があります。
部品が増え、別々の場所で登録するようになると、順番を守るのは難しくなります。

Elixirでは、監視ツリーが、起動と逆の順番で止めていきます。

<span class="listing-number">**サンプルコード21-3**　graceful_stop.exs</span>

```elixir
defmodule Part do
  use GenServer

  def child_spec(name),
    do: %{id: name, start: {__MODULE__, :start_link, [name]}}

  def start_link(name), do: GenServer.start_link(__MODULE__, name)

  @impl true
  def init(name) do
    # 終わる前に、terminate/2 を呼んでもらう
    Process.flag(:trap_exit, true)
    IO.puts("開始: #{name}")
    {:ok, name}
  end

  @impl true
  def terminate(_reason, name), do: IO.puts("終了: #{name}")
end

children = [{Part, "データベース"}, {Part, "投票"}, {Part, "Web"}]
{:ok, sup} = Supervisor.start_link(children, strategy: :one_for_one)
Supervisor.stop(sup)
```

実行結果：

```
開始: データベース
開始: 投票
開始: Web
終了: Web
終了: 投票
終了: データベース
```

`terminate/2`は、プロセスが終わる直前に呼ばれるコールバックです。`:trap_exit`の設定をしておくと、スーパーバイザーに止められるときにも呼ばれます。
ただし、強制終了や電源の故障では呼ばれません。大切なデータは、終わるときではなく、受け付けたときに保存してください。QuickPollが、票を1件ずつ保存しているのも、そのためです。

`docker stop`を実行すると、合図がErlang VMに届き、同じ順番で終わります。
`Endpoint`は、一覧のいちばん最後にありました。最初に止まるので、新しい依頼を受け付けなくなってから、投票サーバー、データベースの順に片付きます。

## ログとTelemetryで観測する

見えないものは、直せません。動いている様子を知る手がかりを、2つ用意します。

### 1行に1件のログ

本番では、記録を1行のJSONにして出しています。集めて検索する道具が、扱いやすいからです。

```
{"message":"Migrations already up","time":"...","level":"info"}
```

`Logger.warning("...", poll_id: id)`のように、付加情報を項目として渡せます。
メッセージの文に埋め込むより、「この投票の記録だけ」と絞り込みやすくなります。
QuickPollの`JSONFormatter`は、決めた項目だけを出します。何でも出すようにすると、パスワードのような秘密の値が混ざります。

### 計測のイベント

Elixirの多くのライブラリは、**Telemetry**という共通のしくみで、「終わった」「何ミリ秒かかった」という出来事を知らせます。
PhoenixもEctoも、はじめから知らせているので、受け取る側を用意するだけで、画面や問い合わせの所要時間がわかります。

自分の処理にも、加えられます。

<span class="listing-number">**サンプルコード21-4**　quick_poll/lib/quick_poll.ex（抜粋）</span>

```elixir
  def vote(id, voter, option) do
    :telemetry.span([:quick_poll, :vote], %{poll_id: id}, fn ->
      result = with_server(id, &PollServer.vote(&1, voter, option))
      {result, %{poll_id: id, result: result_name(result)}}
    end)
  end
```

`:telemetry.span/3`は、渡した関数を実行し、前後の時間を測って知らせます。
投票サーバーのなかではなく、呼び出す側で測っていることに注目してください。順番を待っていた時間も含まれるので、利用者が感じる遅さに近い値になります。

開発中は、`http://localhost:4000/dev/dashboard`を開くと、`Phoenix LiveDashboard`という画面で、集計した値やプロセスの一覧を見られます。
本番でこの画面を使うなら、管理する人だけが開けるように、必ずログインで守ってください。

## 動いているシステムを調べる

準備ができたので、わざと詰まらせてみます。
次のスクリプトは、データベースの書き込みの権利を、別の接続が1秒つかんだままにします。その間に、200人が一斉に投票します。

<span class="listing-number">**サンプルコード21-4**　quick_poll/examples/find_bottleneck.exs（抜粋）</span>

```elixir
vote_all.(1..200)
report.("普段")

# 別の接続が、書き込みの権利を1秒つかんだままにする
{:ok, blocker} = Exqlite.Sqlite3.open(path)
:ok = Exqlite.Sqlite3.execute(blocker, "BEGIN IMMEDIATE")
voting = Task.async(fn -> vote_all.(201..400) end)
Process.sleep(500)

IO.puts("\n--- 詰まっている最中 ---")
QuickPoll.Diagnostics.print()

{time, {:ok, _}} = :timer.tc(fn -> QuickPoll.get(other) end)
IO.puts("ほかの投票の表示: #{Float.round(time / 1000, 1)}ミリ秒")

Process.sleep(500)
:ok = Exqlite.Sqlite3.execute(blocker, "ROLLBACK")
Task.await(voting)
IO.puts("--- 解放したあと ---\n")
report.("詰まったとき")

{:ok, poll} = QuickPoll.get(id)
IO.puts("失われずに残った票: #{map_size(poll.votes)}")
```

実行結果：

```
普段: 200票
  中央値32ミリ秒、最大67ミリ秒

--- 詰まっている最中 ---
メモリ: 70MB
プロセス: 441個
メッセージのたまっているプロセス
  199通 {:poll, "7b1def4e-f393-4bff-b542-cdf9f11652b8"} 実行中: QuickPoll.Store.save_vote/3
ほかの投票の表示: 0.0ミリ秒
--- 解放したあと ---

詰まったとき: 200票
  中央値1085ミリ秒、最大1098ミリ秒
失われずに残った票: 400
```

順番に、原因をたどりましょう。

1. 投票の所要時間が、普段の数十倍になった。遅いのは確かである
2. メッセージのたまっているプロセスは、1つだけだった。`{:poll, ...}`という名前から、どの投票かもわかる
3. 「実行中」は`Store.save_vote/3`だった。計算ではなく、データベースへの保存で待っている
4. ほかの投票の表示は、すぐに終わっている。詰まりは、この投票のプロセスに閉じている

原因は、投票サーバーではなく、書き込みをふさいでいた別の接続だとわかりました。
ふさがりが取れると、待っていた票もすべて受け付けられ、400票が残っています。

全体が遅いのではなく、1つの投票だけが待っている。それが見えるのは、投票ごとにプロセスを分けておいたからです。

### 調べるための道具

表示に使った`QuickPoll.Diagnostics`は、標準の関数を組み合わせた、短いモジュールです。

<span class="listing-number">**サンプルコード21-4**　quick_poll/lib/quick_poll/diagnostics.ex（抜粋）</span>

```elixir
  def busiest(count) do
    Process.list()
    |> Enum.map(&describe/1)
    # 調べている間に終わったプロセスを除く
    |> Enum.reject(&(is_nil(&1) or &1.queue == 0))
    |> Enum.sort_by(& &1.queue, :desc)
    |> Enum.take(count)
  end
```

すべてのプロセスを並べ、メールボックスの長い順に取り出しているだけです。
第18章で、`Process.set_label/1`を使って投票サーバーに名札を付けておいたことが、ここで役に立ちました。

リリースでも、同じように調べられます。システムを止めることも、作り直すこともありません。

```bash
docker exec quick-poll bin/quick_poll rpc \
  "QuickPoll.Diagnostics.print()"
```

`remote`でつなげば、IExで自由に調べられます。
本番のデータを触れる状態なので、変更する関数は呼ばないよう、気を付けてください。つないだIExを抜けるときは、`Ctrl`+`C`を2回押します。`System.stop()`と打つと、本番のシステムのほうが止まります。

### メモリが減らないとき

メモリの使用量が増え続けるときは、次の3つを疑います。

- メールボックスに、メッセージがたまっている（第10章）
- アトムが増え続けている（第12章）
- 大きな文字列の一部を、長く持ち続けている

3つ目は、まだ説明していませんでした。

<span class="listing-number">**サンプルコード21-5**　binary_ref.exs</span>

```elixir
# 10MBの本文から、先頭の100バイトだけを使いたい
body = String.duplicate("a", 10_000_000)

part = binary_part(body, 0, 100)
IO.inspect(byte_size(part), label: "見かけの大きさ")
IO.inspect(:binary.referenced_byte_size(part), label: "つかんでいる大きさ")

copy = :binary.copy(part)
IO.inspect(:binary.referenced_byte_size(copy), label: "写したあと")
```

実行結果：

```
見かけの大きさ: 100
つかんでいる大きさ: 10000000
写したあと: 100
```

64バイトを超える文字列は、プロセスの外の共有の場所に置かれます。その一部を取り出すと、コピーせず、元の文字列の位置だけを覚えます。
速い代わりに、100バイトを持っているだけで、10MBの全体が解放されなくなります。
届いた本文の一部を、サーバーの状態に長く持つときは、`:binary.copy/1`で写しを作ってください。

### 公開する前の点検表

本書で出会った注意点を、まとめておきます。

| 確かめること | 章 |
|---|---|
| 利用者の入力から、アトムを作っていないか | 12 |
| メッセージが、処理するより速くたまる場所はないか | 10、13 |
| 1つのプロセスに、すべての依頼が集まっていないか | 13 |
| 外部のサービスが落ちていても、起動できるか | 11、12 |
| 時間切れになった仕事が、裏で続いても困らないか | 10、16 |
| 失うと困るデータが、プロセスだけにないか | 11、18 |
| 2台で動かしたとき、写しが食い違わないか | 20 |
| 秘密の値が、イメージやログに入っていないか | 21 |

## QuickPollを育てる

QuickPollは、公開できる形になりました。
第2章で、1つの関数から始めたアプリです。計算は純粋な関数のまま変わらず、その周りに、プロセス、監視ツリー、データベース、画面が加わりました。

このままインターネットに公開する前に、まだ足りないものがあります。

- 利用者を確かめるログインと、締め切れる人を限る権限
- 1人が大量の投票を作ることを防ぐ、回数の制限
- データベースの控えと、そこから戻す練習
- 応答時間や失敗の数を外部に集め、異常を知らせるしくみ

どれも、本書で学んだ部品の組み合わせで加えられます。
練習として、`mix phx.gen.auth`でログインを加え、「投票を作った人だけが締め切れる」ようにするところから始めるのがおすすめです。

## この先の学び方

Elixirの世界は、Webのほかにも広がっています。

| 分野 | 名前 | できること |
|---|---|---|
| 組み込み機器 | Nerves | 小さな機械に、監視ツリーごと載せる |
| 数値計算、機械学習 | Nx、Bumblebee | 行列の計算と、学習済みのモデルの利用 |
| 対話できるノート | Livebook | 文章、コード、グラフを1つの画面で扱う |
| データの取り込み | Broadway | 大量のメッセージを、流量を調整しながら処理する |
| 後回しの仕事 | Oban | 失われては困る仕事を、データベースに記録して実行する |
| 静的な型 | Gleam | 同じErlang VMで動く、型付きの言語 |

次に読むものとしては、公式の入門（`https://hexdocs.pm/elixir/introduction.html`）を、はじめから通して読むことをすすめます。知っていることが増えたいま読むと、はじめは気付かなかった説明が目に留まるはずです。
Erlang VMの考え方を深めたいときは、Erlangの公式文書にある「OTP Design Principles」が、もっとも確かな資料です。

わからないことがあれば、Elixir Forum（`https://elixirforum.com`）で、過去の質問を探せます。日本語でも、勉強会やコミュニティが活動しています。

最後に、本書の最初の問いに戻りましょう。
関数型言語や、Erlang VMを学ぶ意味は、何だったのでしょうか。

落ちないように備えるのではなく、落ちても困らないように分ける。
変わる値を守るのではなく、変わらない値を渡し合う。
この2つの考え方は、ほかの言語で書くときにも、そのまま持っていけます。次に共有の変数にロックを付けようとしたとき、または、大きな`try`で全体を囲もうとしたとき、別の分け方がないかを思い出してみてください。

## 本章のまとめ

本章では、リリースの作り方と、動いているシステムを観測して調べる方法を学びました。

- リリースは、Erlang VMごとまとめた配布物である。環境で変わる値は`runtime.exs`で読む
- 監視ツリーは、起動と逆の順番で片付ける
- 計測は、順番を待つ時間も含めて、呼び出す側で行う
- メッセージのたまったプロセスと、そこで実行中の関数から、詰まりの原因をたどる
- 動いているシステムにつなぎ、止めずに調べられる

## 章末演習

本章の演習課題は、GitHubリポジトリに用意しています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/exercises/chapter21/`</span>。
実際に手を動かしてコードを確認しながら理解を深めてください。
