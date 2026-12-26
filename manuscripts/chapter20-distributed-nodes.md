# <b>20章</b> <span>ノードをつなぐ</span><small>1台から複数台へ</small>

## 本章の学習目標

- ノード同士を接続し、離れたプロセスにメッセージを送れる
- 1台で正しい設計が、複数台で壊れる理由を説明できる
- ネットワークが分断されたときの問題を挙げられる
- ノードの接続を安全に保つための注意点を説明できる

## 1台で動いたしくみは、複数台でも通用するのか

利用者が増えたとき、または1台の故障に備えるときは、機械を2台以上に増やします。
Erlang VMには、別の機械で動くErlang VMどうしを、直接つなぐしくみが備わっています。プロセスにメッセージを送る書き方は、相手がどの機械にいても同じです。

それなら、QuickPollも2台に増やすだけで動きそうに思えます。
本章では、実際に2つのノードで動かし、間違った結果が表示されるところから始めます。
分散は、Erlang VMの得意な分野です。それでも、難しさがなくなるわけではありません。何が簡単になり、何が難しいまま残るのかを、見分けられるようになりましょう。

## ノードを接続する

名前を付けて起動したErlang VMを、**ノード**と呼びます。
ターミナルを2つ開き、それぞれで名前の違うIExを起動してください。

```bash
iex --name a@127.0.0.1 --cookie himitsu
```

```bash
iex --name b@127.0.0.1 --cookie himitsu
```

`--cookie`は、つながってよい相手かどうかを確かめる合言葉です。同じ値のノードだけが接続できます。
aのほうで、自分に名前を付けておきます。

```elixir
Process.register(self(), :main)
```

bのほうから接続し、メッセージを送ります。

```elixir
Node.connect(:"a@127.0.0.1")
send({:main, :"a@127.0.0.1"}, {:hello, "bから"})
```

aに戻って`flush()`と打つと、`{:hello, "bから"}`が届いています。`flush/0`は、IExのメールボックスにあるメッセージを、すべて表示する関数です。

名前とノードの組を宛先にしただけで、あとは第9章の`send/2`と同じです。
相手のPIDがわかっていれば、ノードを意識する必要もありません。PIDには、どのノードのものかという情報が含まれています。

同じことを、1つのスクリプトのなかで確かめます。
読み込んでいる`cluster.exs`は、2つ目のノードを起動する補助のファイルです。外の機械からは接続できない設定にしてあります。

<span class="listing-number">**サンプルコード20-1**　hello.exs</span>

```elixir
Code.require_file("../cluster.exs", __DIR__)
Logger.configure(level: :none)

greeter =
  defmodule Greeter do
    def hello(to), do: send(to, {:hello, node()})
  end

Cluster.start("a")
{_peer, b} = Cluster.start_peer("b")

# 動かす関数は、相手のノードにも読み込まれている必要がある
Cluster.copy_module(greeter, b)
pid = Node.spawn(b, Greeter, :hello, [self()])

receive do
  {:hello, from} -> IO.puts("#{Cluster.short(from)}から届いた")
end

IO.inspect(node(pid) == b, label: "pidから居場所がわかる")

# 相手のノードのプロセスも、同じように見張れる
sleeper = Node.spawn(b, :timer, :sleep, [:infinity])
ref = Process.monitor(sleeper)
:erpc.cast(b, :erlang, :halt, [])

receive do
  {:DOWN, ^ref, :process, _, reason} ->
    IO.inspect(reason, label: "ノードごと止まった")
end
```

実行結果：

```
bから届いた
pidから居場所がわかる: true
ノードごと止まった: :noconnection
```

`Node.spawn/4`で、bのノードにプロセスを起動しました。
そのプロセスから、いつもの`send/2`で返事が届いています。モニターも、ノードをまたいで働きます。相手のノードごと止まったときは、`:noconnection`という理由で知らせが届きました。

別の機械にあるプログラムとのやり取りを、一般的な方法で書いてみます。

※ここではJavaで表現しますが、HTTPでほかのプログラムを呼び出す流れは、どの言語でも同じです。

<span class="listing-number">**サンプルコード20-1**　Remote.java</span>

```java
import com.sun.net.httpserver.HttpServer;
import java.net.*;
import java.net.http.*;

void main() throws Exception {
    // 受ける側。値を文字に直して返す
    var address = new InetSocketAddress("127.0.0.1", 0);
    var server = HttpServer.create(address, 0);
    server.createContext("/votes", exchange -> {
        byte[] body = "寿司=3".getBytes("UTF-8");
        exchange.sendResponseHeaders(200, body.length);
        exchange.getResponseBody().write(body);
        exchange.close();
    });
    server.start();

    // 頼む側。届いた文字を、値に戻す
    int port = server.getAddress().getPort();
    var uri = URI.create("http://127.0.0.1:" + port + "/votes");
    try (var client = HttpClient.newHttpClient()) {
        var request = HttpRequest.newBuilder(uri).build();
        var text = HttpResponse.BodyHandlers.ofString();
        var parts = client.send(request, text).body().split("=");
        int votes = Integer.parseInt(parts[1]);
        IO.println(parts[0] + ": " + votes + "票");
    }
    server.stop(0);
}
```

実行結果：

```
寿司: 3票
```

値を文字に直して送り、受け取った側が値に戻しています。
URLを決め、データの形を決め、失敗したときの番号を決める必要もあります。手間はかかりますが、相手がどの言語で書かれていても通じます。

ノードの接続では、Elixirの値がそのまま届きます。
代わりに、相手はErlang VMに限られ、同じモジュールを持っていることを前提にします。
自分たちが作って、一緒に更新する仲間どうしをつなぐための方法であり、よその会社のサービスとつなぐ方法ではありません。

## QuickPollを2台にすると壊れる

2つのノードで、QuickPollを動かします。データベースは、どちらも同じファイルを使います。
前の章のPubSubは、ノードがつながっていれば、別のノードの購読者にも届きます。準備は、これだけで足りるように見えます。

次のコードは、bで花子が投票し、続いてaで太郎が投票したときに、aの画面に届く知らせを調べます。

<span class="listing-number">**サンプルコード20-2**　quick_poll/examples/two_nodes.exs（抜粋）</span>

```elixir
# 両方のノードに、この投票を受け持つプロセスができる
{:ok, _} = QuickPoll.get(id)
{:ok, _} = on_b.(:get, [id])
:ok = QuickPoll.subscribe(id)

receive_votes = fn ->
  receive do
    {:poll_updated, poll} -> poll.votes
  after
    1000 -> :nothing
  end
end

:ok = on_b.(:vote, [id, "花子", "寿司"])
IO.inspect(receive_votes.(), label: "bで投票。aに届いた知らせ")

{:ok, poll} = QuickPoll.get(id)
IO.inspect(poll.votes, label: "aのプロセスが持つ写し")

{:ok, poll} = QuickPoll.Store.load(id)
IO.inspect(poll.votes, label: "データベース")

:ok = QuickPoll.vote(id, "太郎", "カレー")
IO.inspect(receive_votes.(), label: "aで投票。全員に届いた知らせ")
```

実行結果：

```
bで投票。aに届いた知らせ: %{"花子" => "寿司"}
aのプロセスが持つ写し: %{}
データベース: %{"花子" => "寿司"}
aで投票。全員に届いた知らせ: %{"太郎" => "カレー"}
```

1行目を見ると、bでの投票は、aにも届いています。PubSubは、ノードを越えて働きました。
問題は、最後の行です。太郎の票だけになり、花子の票が消えています。

データベースには、2人の票が正しく残っています。
間違っているのは、aの投票サーバーが持っていた写しです。

1. 花子と太郎の画面は、別々のノードにある
2. aとbのそれぞれに、同じ投票を受け持つサーバーが起動した
3. 花子の票を受け付けたのは、bのサーバーだけだった
4. aのサーバーは、花子の票を知らないまま、太郎の票を足した結果を全員に配った

第18章では、「プロセスが持つのは写しなので、失っても構わない」と考えました。
その裏には、「写しを持つプロセスは1つだけ」という前提がありました。1台で正しかった設計は、2台になったときに、前提が崩れたのです。

どのプログラムも、落ちていません。エラーも出ていません。
開発中は1台で動かすので、気付くのは公開したあとです。分散の不具合がやっかいなのは、このためです。

## プロセスをどこに置くか

同じ投票を受け持つサーバーが2つできたのは、`Registry`がノードごとの台帳だからです。
カウンターを使って、確かめます。

<span class="listing-number">**サンプルコード20-3**　where_is_it.exs</span>

```elixir
Code.require_file("../cluster.exs", __DIR__)
Logger.configure(level: :none)

counter =
  defmodule Counter do
    use GenServer

    def start(name), do: GenServer.start(__MODULE__, 0, name: name)
    def add(name), do: GenServer.call(name, :add)

    # 台帳を起動し、頼んだ側が終わっても残るようにする
    def start_registry do
      opts = [keys: :unique, name: Names]
      {:ok, pid} = Registry.start_link(opts)
      Process.unlink(pid)
      :ok
    end

    @impl true
    def init(count), do: {:ok, count}

    @impl true
    def handle_call(:add, _from, n), do: {:reply, n + 1, n + 1}
  end

Cluster.start("a")
{_peer, b} = Cluster.start_peer("b")
Cluster.copy_module(counter, b)
on_b = fn fun, args -> :erpc.call(b, Counter, fun, args) end

# Registryは、ノードごとの台帳
:ok = Counter.start_registry()
:ok = on_b.(:start_registry, [])
local = {:via, Registry, {Names, "lunch"}}
{:ok, _} = Counter.start(local)
{:ok, _} = on_b.(:start, [local])
votes = {Counter.add(local), on_b.(:add, [local])}
IO.inspect(votes, label: "Registry（aで1票、bで1票）")

# :global は、つながったノード全体の台帳
global = {:global, "lunch"}
{:ok, _} = Counter.start(global)
{:error, {:already_started, _}} = on_b.(:start, [global])
votes = {Counter.add(global), on_b.(:add, [global])}
IO.inspect(votes, label: ":global（aで1票、bで1票）")
```

実行結果：

```
Registry（aで1票、bで1票）: {1, 1}
:global（aで1票、bで1票）: {1, 2}
```

`Registry`では、同じ名前のカウンターがaとbに1つずつでき、それぞれ1票と数えました。
`:global`は、つながっているすべてのノードで共有する台帳です。bで同じ名前を使おうとすると断られ、2票目はaにいる同じカウンターに届きました。

QuickPollでも、名前の付け方を`:global`に変えられるようにしてあります。

<span class="listing-number">**サンプルコード20-2**　quick_poll/lib/quick_poll.ex（抜粋）</span>

```elixir
  # 既定では、ノードごとに名前を探す。
  # 複数のノードで動かすときに :global を選ぶと、全体で1つになる（第20章）
  defp name(id) do
    case Application.get_env(:quick_poll, :placement, :local) do
      :local -> {:via, Registry, {QuickPoll.Registry, id}}
      :global -> {:global, {QuickPoll, id}}
    end
  end
```

先ほどのスクリプトに`global`を付けて実行すると、結果が変わります。

```
bで投票。aに届いた知らせ: %{"花子" => "寿司"}
aのプロセスが持つ写し: %{"花子" => "寿司"}
データベース: %{"花子" => "寿司"}
aで投票。全員に届いた知らせ: %{"太郎" => "カレー", "花子" => "寿司"}
```

投票サーバーが全体で1つになり、2人の票がそろいました。

直し方は、これだけではありません。

| 方法 | よい点 | 気を付ける点 |
|---|---|---|
| `:global`で、全体で1つにする | 1台のときの考え方が、そのまま使える | 別のノードへの往復が増える。分断に弱い（次の節） |
| 投票ごとに、受け持つノードを決める | 台数を増やすほど、多くの投票を受け持てる | ノードが増減したときに、受け持ちを移すしくみが要る |
| 写しを信じず、データベースに尋ねる | プロセスがいくつあっても、結果がそろう | データベースへの問い合わせが増える |

3つ目の方法も試しました。
保存したあと、写しに足すのではなく、データベースから読み直した結果を配るように`PollServer`を変えると、`:global`を使わなくても、最後の知らせに2人の票がそろいました。
ただし、これだけでは足りません。締め切ったかどうかの確認は、まだ古い写しで行っています。片方のノードで締め切ったあとに、もう片方が票を受け付けてしまうおそれがあるので、締め切りの確認も、保存と同じトランザクションのなかでデータベースに尋ねる必要があります。

どれを選ぶかは、「正しい記録を、誰が持つか」で決まります。
多くのWebアプリケーションでは、3つ目のように、データベースを頼るのが堅実です。プロセスは、変化を知らせることと、画面を持つことに使います。

## 分散の難しさ

`:global`を選べば、解決したように見えます。ところが、ネットワークは切れることがあります。

2つのノードがどちらも動いているのに、間の通信だけが途切れる状態を、**ネットワークの分断**と呼びます。
aとbの接続をわざと切り、それぞれのノードで`:leader`という名前を登録します。

<span class="listing-number">**サンプルコード20-4**　net_split.exs（抜粋）</span>

```elixir
{:yes, on_a} = Holder.start(:leader)

IO.inspect(on_b.(Holder, :start, [:leader]) |> elem(0),
  label: "接続中にbで登録"
)

# 接続を切ると、bから見て、名前の持ち主がいなくなる
Node.disconnect(b)

wait.(wait, fn ->
  on_b.(:global, :whereis_name, [:leader]) == :undefined
end)

{:yes, pid_b} = on_b.(Holder, :start, [:leader])
IO.puts("切断中: aにもbにも :leader がいる")

# つなぎ直すと、重複が見つかり、片方が強制終了される
true = Node.connect(b)
:global.sync()

wait.(wait, fn ->
  not Process.alive?(on_a) or not on_b.(Process, :alive?, [pid_b])
end)

survivors =
  Enum.count(
    [Process.alive?(on_a), on_b.(Process, :alive?, [pid_b])],
    & &1
  )

IO.puts("再接続後: 生き残ったのは#{survivors}つだけ")
```

実行結果：

```
接続中にbで登録: :no
切断中: aにもbにも :leader がいる
再接続後: 生き残ったのは1つだけ
```

つながっている間、bで同じ名前は登録できませんでした。
切れると、bから見て、aは「いなくなった」相手です。bは名前が空いたと判断し、登録に成功しました。aにも、もとの持ち主が残っています。全体で1つのはずのものが、2つになりました。

つなぎ直すと、重複が見つかり、片方が強制終了されました。
そのプロセスだけが持っていた状態は、失われます。QuickPollなら、分断の間に片方で受けた票が、写しから消えることになります。データベースに保存してあれば、読み直して元に戻せます。

相手が止まったのか、通信だけが切れたのかを、外から見分ける確実な方法はありません。
これは、Erlangの弱点ではなく、機械を2台以上に分けたときに、必ず出会う問題です。

ほかにも、1台では考えなくてよかったことが加わります。

- メッセージは、途中で失われることがある。返事がないときに、届いていないのか、処理が遅いのかは区別できない
- 機械ごとに、時計が少しずつずれている。「あとから届いた票を優先する」という決まりを、時刻だけで判断すると間違える
- ノードを1台ずつ更新する間は、新旧のプログラムが混ざって動く。メッセージの形を変えると、片方が理解できない

どうしても必要になるまでは、1台で動かすのも、立派な選択です。
Erlang VMは、1台の機械のCPUコアをよく使い切ります。1台の性能を上げ、データベースの控えを取り、止まったらすぐに起動し直せるようにしておくほうが、確実に動くことも多くあります。

## 接続を安全に保つ

つながったノードは、互いを全面的に信用します。
相手のノードで、どんな関数でも実行でき、ファイルを消すことも、秘密の設定を読むこともできます。合言葉を知られることは、その機械の操作を許すことと同じです。

次の3つを守ってください。

### 合言葉を、推測できない値にする

先ほどの例の`himitsu`は、手元で試すためのものです。本番では、`openssl rand -hex 24`などで作った長い値を、環境変数で渡します。ソースコードやコンテナーのイメージには入れません。

### 接続用のポートを、インターネットに公開しない

ノードの接続には、名前を案内する`epmd`の4369番と、ノードごとのポートが使われます。仲間の機械だけがつながる、内側のネットワークに置きます。

### 通信の中身を守る

標準の接続は暗号化されません。信用できないネットワークを通るなら、TLSで暗号化する設定か、VPNを使います。

合言葉は、間違った相手とつながることを防ぐためのもので、攻撃を防ぐ鍵としては弱いものです。
守りの中心は、ネットワークを分けることだと考えてください。

## QuickPollを育てる

2つのノードで投票の結果をそろえるために、QuickPollには2つの設定を用意しました。

1つ目は、先ほどの`:placement`です。`config/runtime.exs`などに`config :quick_poll, :placement, :global`と書くと、投票サーバーが全体で1つになります。
2つ目は、ノードを見つける方法です。

<span class="listing-number">**サンプルコード20-2**　quick_poll/config/runtime.exs（抜粋）</span>

```elixir
  dns_query = System.get_env("DNS_CLUSTER_QUERY")
  config :quick_poll, :dns_cluster_query, dns_query
```

クラウドでは、機械の住所が、起動するたびに変わります。
`DNSCluster`は、決められた名前をDNSに尋ね、返ってきた住所のノードに自動で接続するライブラリです。Phoenixのひな形に、はじめから含まれています。設定がなければ、何もしません。

本書の構成には、まだ制限があります。
SQLiteのファイルは、別の機械のノードから共有するのに向いていません。2台以上で本当に動かすなら、第18章で説明したPostgreSQLへの切り替えが必要です。
切り替えても、この章の結論は変わりません。同じ実験をPostgreSQLで行っても、ノードごとの写しは食い違い、`:global`で1つにまとめると解決しました。データベースを変えることと、プロセスの置き場所を決めることは、別の問題です。
そのうえで、分断が起きたときに何を優先するかを、アプリの性質に合わせて決めます。昼食の投票なら、少しの食い違いは笑って済みます。議決の投票なら、確かめられないときは受け付けないほうが安全です。

これで、QuickPollの設計は出そろいました。
最後の章では、このアプリを公開できる形にまとめ、動いている様子を見守る方法を学びます。

## 本章のまとめ

本章では、ノードをつなぐしくみと、台数を増やしたときに生まれる問題を学びました。

- つながったノードのプロセスには、同じ`send/2`でメッセージが届く
- `Registry`はノードごと、`:global`はつながった全体の台帳である
- プロセスが写しを持つ設計は、台数が増えると前提が崩れる
- 分断が起きると、全体で1つのはずのものが2つになりうる
- ノードの接続は強い権限を渡すので、合言葉とネットワークの両方で守る

## 章末演習

本章の演習課題は、GitHubリポジトリに用意しています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/exercises/chapter20/`</span>。
実際に手を動かしてコードを確認しながら理解を深めてください。

### 次のステップ

最後の章では、アプリケーションを公開し、動いている様子を観測します。
基礎課題が完了したら、次の章に進みましょう。
