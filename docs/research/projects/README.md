# QuickPollを、本物のプロジェクトにする

2章、12章、14章、16〜21章の材料です。[quickpoll](../quickpoll/README.md)の1ファイルのコードを、Mixプロジェクトに育てました。どちらも、テストと例を自動で検査しています。`web`は、本に載せる完成形として`sample-code/quick_poll/`に移しました。

| プロジェクト | 内容 | 章 |
|---|---|---|
| [core](core) | OTPだけで作った本体。外部のライブラリは使わない | 2、12、14 |
| [web](../../../sample-code/quick_poll) | Phoenix、Ecto（SQLite）、LiveViewを加えた完成形 | 16〜21 |

`QuickPoll.Poll`（投票の決まり）は、2つのプロジェクトで**1文字も違いません**。画面やデータベースを足しても、計算は変えずに済みます。

## 動かす

```bash
cd docs/research/projects/core
mix test
iex -S mix
```

IExでは、次のように試せます。

```elixir
QuickPoll.open("lunch", "昼食", ["カレー", "寿司"])
QuickPoll.vote("lunch", "花子", "寿司")
QuickPoll.results("lunch")
```

画面のあるほうは、次の手順です。

```bash
cd sample-code/quick_poll
mix setup
mix phx.server
```

ブラウザーで`http://localhost:4000`を開きます。通常のウィンドウとプライベートウィンドウで同じ投票を開き、片方で投票してみてください。

## 2章：Mixプロジェクト

`mix new quick_poll --sup`が作るファイルと、Java（Maven）での対応です。

| ファイル | 役割 | Mavenでの対応 |
|---|---|---|
| `mix.exs` | プロジェクトの設定と依存関係。設定もElixirのコードで書く | `pom.xml` |
| `lib/` | 本体のコード | `src/main/java` |
| `test/`、`test_helper.exs` | テスト。`.exs`は、コンパイルした結果をファイルに残さない | `src/test/java` |
| `.formatter.exs` | `mix format`の設定 | 標準では、ない |
| `lib/quick_poll/application.ex` | 起動時に立ち上げる監視ツリー（`--sup`のとき） | 標準では、ない |

`@doc`に書いた例は、`doctest`でテストになります。例の`:world`を`:hello`に書き換えると、文書の誤りとして見つかります。

```
  1) doctest QuickPoll.hello/0 (1) (QuickPollTest)
     test/quick_poll_test.exs:3
     Doctest failed
     doctest:
       iex> QuickPoll.hello()
       :hello
     code:  QuickPoll.hello() === :hello
     left:  :world
     right: :hello
```

## 14章：プロセスのあるコードをテストする

見てほしいのは、[poll_server_test.exs](core/test/quick_poll/poll_server_test.exs)と[quick_poll_test.exs](core/test/quick_poll_test.exs)です。

| 場面 | 方法 |
|---|---|
| 計算の決まり | 純粋な関数として、プロセスなしで確かめる |
| プロセスの起動と片付け | `start_supervised!/1`。テストの終わりに自動で止まる |
| いつか届く知らせ | `assert_receive`で待つ。決めた時間だけ眠るのは避ける |
| 落ちたことの確認 | `Process.monitor/1`と`:DOWN` |
| 外への通知 | ビヘイビアの実装を差し替え、テストのプロセスへ送る |

### 時間を決めて待つと、不安定になる

[01_sleep_or_receive.exs](../testing/01_sleep_or_receive.exs)の結果です。1〜6ミリ秒かかる仕事を、2つの方法で待ちました。

```
5ミリ秒待つ:     500回のうち失敗 159回、3127ミリ秒
知らせを待つ:    500回のうち失敗 0回、2429ミリ秒
```

知らせを待つほうは、失敗がないうえに、合計の時間も短くなりました。

### 名前を共有すると、同時に実行できない

[02_shared_name.exs](../testing/02_shared_name.exs)の結果です。

```
名前を共有: 2件のうち、失敗 1件
名前なし:   2件のうち、失敗 0件
```

### 繰り返すと、隠れた問題が見つかる

`mix test --repeat-until-failure 1000`は、失敗するまで、最大1,000回テストを繰り返します。このプロジェクトでも、1回では通ったテストから、本体の問題が2つ見つかりました。

- **再起動の上限を、全部の投票で共有していた。** 1つの投票が落ち続けると、ほかの投票まで消えた。投票ごとに専用のスーパーバイザーを挟んで直した（[教材17](../hands-on/README.md)）
- **`Registry.lookup/2`が、終わった直後のプロセスを返した。** 生きているかも確かめる`GenServer.whereis/1`に変えた。それでも、探してから呼ぶまでの間に終わることはある

直したあとは、1,000回繰り返しても失敗しませんでした。14章で、この体験をそのまま読者に見せられます。

## 16章：ライブラリとマクロ

Erlangのコードと文書の読み方は、[erlang](../erlang/README.md)にまとめています。

### 結果を、外部のサービスへ知らせる

締め切ると、決められたURLへ結果をJSONで送ります。HTTPクライアントには[Req](https://req.hexdocs.pm/)を使いました。

| 見る場所 | わかること |
|---|---|
| [notifier.ex](../../../sample-code/quick_poll/lib/quick_poll/notifier.ex) | ビヘイビアで約束を決め、`Task.Supervisor`の下で送る |
| [webhook.ex](../../../sample-code/quick_poll/lib/quick_poll/notifier/webhook.ex) | 待つ時間の上限、再送、2回届いたときの目印 |
| [notifier_test.exs](../../../sample-code/quick_poll/test/quick_poll/notifier_test.exs) | 本物の通信をせずに、失敗と再送を確かめる |

- 投票のプロセスから直接送ると、相手の返事を待つ間、投票が止まる。別のプロセスに分けると止まらない（テストで確認）
- Reqは、POSTを既定では再送しない。2回届くと困る処理が多いからである。再送するなら、同じ知らせだとわかる番号を付ける
- 再送しても、届くことは保証できない。送る前にVMが止まれば失われる。必ず届けたいなら、送る予定をデータベースに書いておく
- 送り先を利用者に入力させると、サーバーの内側へのアクセスに悪用される。この例では、運用する人が`WEBHOOK_URL`で決める

`web`の`Notifier`は、投票のidも渡すので、`core`とは引数が1つ違います。

### バージョンの条件（04_versions.exs）

```
~> 0.7    ["0.7.5", "0.7.9", "0.8.0"]
~> 0.7.5  ["0.7.5", "0.7.9"]
~> 1.0    ["1.0.0", "1.4.0"]
>= 1.0.0  ["1.0.0", "1.4.0", "2.0.0"]
正式版の前の版: false
```

`~>`は、書いた桁の1つ上が変わらない範囲を表します。実際に使う版は`mix.lock`が記録するので、コミットします。

### コードはデータである（01_quote.exs）

```
1 + 2: {:+, [context: Elixir, imports: [{1, Kernel}, {2, Kernel}]], [1, 2]}
関数の呼び出し: {:vote, [], [{:poll, [], Elixir}, "寿司"]}
組み立てたコード: 1 + 2 * 3
実行した結果: 7

if の正体
case open? do
  x when :erlang.orelse(:erlang."=:="(x, false), :erlang."=:="(x, nil)) -> :closed
  _ -> :vote
end

|> の正体
Enum.frequencies(votes |> Map.values())
```

### 関数では書けないものだけを、マクロにする（02_first_macro.exs）

```
関数:   失敗: 理由はわからない
マクロ: 失敗: map_size(votes) == 2（左は1、右は2）
left は変わらない: 外側の変数
```

関数に届くのは、比べた結果の`false`だけです。マクロは比べる前のコードを受け取るので、何を比べたかまで伝えられます。ExUnitの`assert`が、`==`の左右を表示できるのも同じ理由です。

### useの正体（03_what_use_does.exs）

```
use あり: child_spec/1、code_change/3、handle_call/3、handle_cast/2、handle_info/2、init/1、terminate/2
use なし: init/1
加わった child_spec: %{id: WithUse, restart: :transient, start: {WithUse, :start_link, [:arg]}}

use の正体
(
  require GenServer
  GenServer.__using__(restart: :transient)
)

use なしの状態: 0
```

継承との違いは、書き加えられた関数が、自分のモジュールの関数になることです。親にあたるものは、実行時には残りません。

### 試していて見つけた落とし穴

- **`if`で囲んでも、中の`import`は読み込まれる。** 観測の画面を`only: :dev`の依存にすると、本番のコンパイルが失敗した。`if`の条件に関係なく、中のマクロがコンパイル時に展開されるためである
- **使うOTPの部品は、`mix.exs`に書く。** 書かずに`:httpc`を使うと、中のモジュールが見つからず失敗した。Mixが、宣言のない部品を検索先から外すためである

## 17章：PlugとPhoenix

[plug_basics.exs](../../../sample-code/quick_poll/examples/plug_basics.exs)は、Phoenixを使わない小さなサーバーです。

```bash
cd sample-code/quick_poll
mix run --no-start examples/plug_basics.exs
```

```
関数として: {200, "hanakoさん #PID<0.101.0>"}
1件目: {200, "taroさん #PID<0.545.0>"}
失敗する依頼: 500
その次: {200, "jiroさん #PID<0.549.0>"}
サーバーは動いているか: true
```

- `conn`を受け取り、変えた`conn`を返すだけなので、サーバーがなくても関数として試せる
- この例では毎回つなぎ直すので、pidが変わる。1件が例外で終わっても、次の依頼には影響しない
- 受け持つプロセスの単位は、HTTPの版で違う。Banditで確かめると、HTTP/1.1では接続ごと、HTTP/2では依頼ごとに1つだった
- URLやフォームの値は、文字列のキーで届く（[poll_controller.ex](../../../sample-code/quick_poll/lib/quick_poll_web/controllers/poll_controller.ex)）
- テンプレートに埋め込んだ値は、自動でエスケープされる（テストで確認）

## 18章：Ecto

| 見る場所 | わかること |
|---|---|
| [poll_record.ex](../../../sample-code/quick_poll/lib/quick_poll/store/poll_record.ex) | チェンジセットは、入力から変更点とエラーを計算する、ただの値 |
| [store.ex](../../../sample-code/quick_poll/lib/quick_poll/store.ex) | 表の行と、計算に使う`Poll`を、境界で変換する |
| [マイグレーション](../../../sample-code/quick_poll/priv/repo/migrations/20261226000000_create_polls.exs) | 1人1票を、最後に守るのは一意制約 |
| [poll_server.ex](../../../sample-code/quick_poll/lib/quick_poll/poll_server.ex) | 保存してから返事をする。落ちたら、読み直して始める |

11章から持ち越した「再起動で票が消える」問題に、ここで答えが出ます。テストでは、投票のプロセスを強制終了しても、票が残ることを確かめています。

気をつける点は次のとおりです。

- 関連は自動では読み込まれない。`Repo.preload/2`で、必要なものを明示する
- 投票のプロセスもデータベースを使うので、テストは`async: false`にする。テストが終わる前に、プロセスも止める
- SQLiteは、同時に1つしか書き込めない。新しいデータベースに複数の接続で同時につなぐと、`database is locked`の記録が出ることがあった

## 19章：LiveView

[poll_live_show.ex](../../../sample-code/quick_poll/lib/quick_poll_web/live/poll_live_show.ex)を、GenServerと見比べてください。

| GenServer | LiveView |
|---|---|
| `init/1` | `mount/3` |
| 状態 | `socket.assigns` |
| `handle_call/3` | `handle_event/3`（ブラウザーからの操作） |
| `handle_info/2` | `handle_info/2`（同じ） |
| 返事 | `render/1`の差分を、ブラウザーに送る |

- `mount/3`は、最初のHTTPと、つながったあとの2回呼ばれる。購読は`connected?/1`で確かめてから行う
- 先に購読し、そのあとで読む。順番が逆だと、間の更新を見落とす
- 自分で定義した関数の名前が`show`だと、`CoreComponents`の関数とぶつかり、コンパイルエラーになる

### 本物のブラウザーで確かめたこと

リリース版（`MIX_ENV=prod`）を起動し、2つのブラウザーで操作しました（2026-12-26、Chrome）。

| 操作 | 結果 |
|---|---|
| 片方で投票する | もう片方の画面も、読み込み直さずに変わる |
| サーバーを止めて、起動し直す | 画面は自動でつながり直す。票は残っている |
| フォームの入力中に、サーバーを起動し直す | 書きかけの題名が残っている |

## 20章：ノードをつなぐ

[distributed](../distributed)の4本は、1つのコマンドの中で2つのノードを起動します。接続を受け付けるのは、手元のコンピューターの中だけです。実行すると、`epmd`という小さな番人のプログラムが残ることがあります。止めるときは`epmd -kill`を使います。

### 別のノードにも、同じ`send`で届く（01_two_nodes.exs）

```
つながった相手: ["b"]
bからのメッセージが届いた
pidから居場所がわかる: true
プロセスの終了理由: :noconnection
ノードの停止にも気づいた
```

動かす関数のモジュールは、相手のノードにも読み込まれている必要があります。

### 名前の届く範囲（02_where_is_it.exs）

```
Registry（aで1票、bで1票）: {1, 1}
:global（aで1票、bで1票）: {1, 2}
```

### 接続が切れると、`:global`の名前も二重になる（03_net_split.exs）

```
接続中にbで登録: :no
切断中: aにもbにも :leader がいる
再接続後: 生き残ったのは1つだけ
```

つなぎ直すと、片方が強制終了されます。票をプロセスだけに持っていれば、その分は失われます。

### つながった直後は、名簿がそろっていない（04_global_delay.exs）

```
接続できた: true
直後にbから見えるか: false
そろうまでの時間: 211ミリ秒
そのあとbから見えるか: true
```

このわずかな間は、`:global`でも同じ名前を2つ登録できてしまいます。

### QuickPollを2つのノードで動かす

[two_nodes.exs](../../../sample-code/quick_poll/examples/two_nodes.exs)の結果です。画面への配信はノードを越えて届きますが、これだけでは正しく動きません。

```
bで投票。aに届いた知らせ: %{"花子" => "寿司"}
aのプロセスが持つ写し: %{}
データベース: %{"花子" => "寿司"}
aで投票。全員に届いた知らせ: %{"太郎" => "カレー"}
```

最後の知らせから、花子の票が消えています。票はデータベースに残っていますが、aのプロセスが持つ写しが古いので、間違った結果が全員の画面に配られました。

投票を受け持つプロセスを、全体で1つにすると直ります（`global`を付けて実行）。

```
bで投票。aに届いた知らせ: %{"花子" => "寿司"}
aのプロセスが持つ写し: %{"花子" => "寿司"}
データベース: %{"花子" => "寿司"}
aで投票。全員に届いた知らせ: %{"太郎" => "カレー", "花子" => "寿司"}
```

ただし、`:global`には上の2つの弱点があります。ほかに、「保存したあとで、データベースから読み直した結果を配る」という直し方もあります。写しで試すと、`:global`なしでも最後の知らせに2人の票がそろいました。ただし、締切の確認は古い写しで行うので、そちらもデータベースに尋ねる必要があります。

**本への提案:** 20章は、この失敗を中心に組み立てる。「1台で正しかった設計が、2台では壊れる」ことを、QuickPollで体験できる。

## 21章：リリースと観測

### リリースとコンテナー

[Dockerfile](../../../sample-code/quick_poll/Dockerfile)は2段に分けています。1段目でリリースを作り、2段目には、動かすのに要るものだけを入れます。

```bash
cd sample-code/quick_poll
docker build -t quick-poll .
export SECRET_KEY_BASE=$(openssl rand -hex 48)
export RELEASE_COOKIE=$(openssl rand -hex 24)
docker run --rm --name quick-poll --cpus=1.5 --memory=256m \
  -p 127.0.0.1:4000:4000 -v quick-poll-data:/data \
  -e SECRET_KEY_BASE -e RELEASE_COOKIE -e PHX_HOST=localhost quick-poll
```

確かめた結果は次のとおりです（2026-12-26、Docker、arm64）。

| 確かめたこと | 結果 |
|---|---|
| イメージの大きさ | 195MB。うち、リリースは35MB |
| 中にあるもの | ElixirとMixのコマンドは入らない。Erlang VMはリリースに含まれる |
| `--cpus=1.5` | スケジューラーは1つになった |
| メモリ | 投票50件の直後で、256MBのうち約160MBを使用 |
| 読み取り専用のファイルシステム、一般の利用者 | 書き込み先を`/data`と`/tmp`に限れば動く |
| `docker stop` | 1秒かからず、終了コード0で終わる |
| 新しいコンテナーで起動し直す | 票が残っている |
| `SECRET_KEY_BASE`がない | 起動せず、何が足りないかを表示する |

### コンテナーで見つけた落とし穴

- **ノードの合言葉（cookie）が、イメージに入る。** リリースを作るときに`releases/COOKIE`へ書かれる。イメージを読める人に知られるので、起動時に`RELEASE_COOKIE`で別の値を渡す。違う値では接続できないことも確かめた
- **ひな形の`.dockerignore`は、`priv/static/assets/`を除く。** アセットのビルドを使わない構成（`--no-assets`）では、画面のJavaScriptまで除かれる。この例では、送るものだけを書く形に変えた
- **`libsctp1`がないと、OTP 29は警告を出す。** 動作に問題はなかったが、`rpc`の出力に混ざって読みにくい
- **`rpc`から出したログは、本体のログに現れなかった。** ログを試すときは、アプリケーションの中のプロセスから出す

### ログと計測

| 見る場所 | わかること |
|---|---|
| [json_formatter.ex](../../../sample-code/quick_poll/lib/quick_poll/json_formatter.ex) | 1件を1行のJSONにする。決めた項目だけを出し、秘密の値が混ざるのを防ぐ |
| [quick_poll.ex](../../../sample-code/quick_poll/lib/quick_poll.ex)の`vote/3` | `:telemetry.span/3`で、待ち時間を含めた所要時間を知らせる |
| [telemetry.ex](../../../sample-code/quick_poll/lib/quick_poll_web/telemetry.ex) | 何を集計するかの一覧。投票のidのように、種類が増え続ける値では分類しない |

開発中は、`mix phx.server`のあとに`http://localhost:4000/dev/dashboard`を開くと、Phoenix LiveDashboardで計測値とプロセスを眺められます。本番では、この画面を入れていません。

### わざと詰まらせて、原因をたどる

[find_bottleneck.exs](../../../sample-code/quick_poll/examples/find_bottleneck.exs)は、別の接続がデータベースの書き込みを1秒ふさいだ状態で、200人が投票します。

```
普段: 200票、中央値12ミリ秒、最大25ミリ秒

--- 詰まっている最中 ---
メモリ: 72MB
プロセス: 441個
メッセージのたまっているプロセス
  199通 {:poll, "e16da928-9a39-4777-acba-0d5e242d6581"} 実行中: QuickPoll.Store.save_vote/3
ほかの投票の表示: 0.0ミリ秒
--- 解放したあと ---

詰まったとき: 200票、中央値1087ミリ秒、最大1098ミリ秒
失われずに残った票: 400
```

たどり方は次のとおりです。

1. 計測値から、投票が急に遅くなったことがわかる
2. [Diagnostics](../../../sample-code/quick_poll/lib/quick_poll/diagnostics.ex)が、メッセージのたまっているプロセスを示す。`Process.set_label/1`で名前を付けたので、どの投票かもわかる
3. 「実行中」の欄が`Store.save_vote/3`なので、計算ではなく、データベースへの書き込みで待っている
4. ほかの投票の表示は遅れていない。詰まりは、この投票のプロセスに閉じている

動いているリリースでも、同じように調べられます。止めたり、コードを変えたりする必要はありません。

```bash
docker exec quick-poll bin/quick_poll rpc "QuickPoll.Diagnostics.print()"
```

## まだ足りないもの

- ログインと権限。いまは、ブラウザーごとの番号で投票者を区別している。別のブラウザーを使えば、もう一度投票できる。締切も、誰でもできる
- インターネットへの公開と、計測値を外部のサービスに集める手順

## PostgreSQLへの切り替えの実地確認（2026-12-27）

`quick_poll`の写しで、依存（`postgrex` 0.23.1）、アダプター、接続先だけを変えて確かめた。サーバーは、Homebrew版の14.24とDocker版の16.16（`postgres:16-alpine`）を使った。

| 確かめたこと | 結果 |
|---|---|
| `mix test` | 14.24と16.16の両方で34件成功 |
| `examples/`のクエリ、トランザクション | SQLiteと同じ出力。データベースを作る`support.exs`は書き換えが要る |
| 同じ人の50回の同時投票 | 残る票は1行 |
| 2ノード（`two_nodes.exs`） | SQLiteと同じく写しが食い違い、`global`で解決 |
| 詰まりの診断（`LOCK TABLE votes`で1秒止める） | 199通がたまり、`Store.save_vote/3`と表示。400票とも残った |
| リリース（`DATABASE_URL`で接続） | マイグレーションの後に起動し、画面は200。終了の合図で終了コード0 |

違いとして見つかったこと。

- 300文字の選択肢は、SQLiteでは保存でき、PostgreSQLでは`string_data_right_truncation`の例外になる。選択肢を50文字までとする検証を、完成形に加えた
- NUL文字（コード0）や正しくないUTF-8を含む題名は、SQLiteでは保存でき、PostgreSQLでは`character_not_in_repertoire`の例外になる。完成形では検証していない。ブラウザーの普通の操作では入力できず、起きても、その依頼だけが失敗する
