# QuickPollを、本物のプロジェクトにする

2章と14〜21章の材料です。[quickpoll](../quickpoll/README.md)の1ファイルのコードを、Mixプロジェクトに育てました。どちらも、テストと例を自動で検査しています。

| プロジェクト | 内容 | 章 |
|---|---|---|
| [core](core) | OTPだけで作った本体。外部のライブラリは使わない | 2、12、14 |
| [web](web) | Phoenix、Ecto（SQLite）、LiveViewを加えた完成形 | 17〜21 |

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
cd docs/research/projects/web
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

## 17章：PlugとPhoenix

[plug_basics.exs](web/examples/plug_basics.exs)は、Phoenixを使わない小さなサーバーです。

```bash
cd docs/research/projects/web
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
- URLやフォームの値は、文字列のキーで届く（[poll_controller.ex](web/lib/quick_poll_web/controllers/poll_controller.ex)）
- テンプレートに埋め込んだ値は、自動でエスケープされる（テストで確認）

## 18章：Ecto

| 見る場所 | わかること |
|---|---|
| [poll_record.ex](web/lib/quick_poll/store/poll_record.ex) | チェンジセットは、入力から変更点とエラーを計算する、ただの値 |
| [store.ex](web/lib/quick_poll/store.ex) | 表の行と、計算に使う`Poll`を、境界で変換する |
| [マイグレーション](web/priv/repo/migrations/20261226000000_create_polls.exs) | 1人1票を、最後に守るのは一意制約 |
| [poll_server.ex](web/lib/quick_poll/poll_server.ex) | 保存してから返事をする。落ちたら、読み直して始める |

11章から持ち越した「再起動で票が消える」問題に、ここで答えが出ます。テストでは、投票のプロセスを強制終了しても、票が残ることを確かめています。

気をつける点は次のとおりです。

- 関連は自動では読み込まれない。`Repo.preload/2`で、必要なものを明示する
- 投票のプロセスもデータベースを使うので、テストは`async: false`にする。テストが終わる前に、プロセスも止める
- SQLiteは、同時に1つしか書き込めない。新しいデータベースに複数の接続で同時につなぐと、`database is locked`の記録が出ることがあった

## 19章：LiveView

[poll_live_show.ex](web/lib/quick_poll_web/live/poll_live_show.ex)を、GenServerと見比べてください。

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
bからの手紙が届いた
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

[two_nodes.exs](web/examples/two_nodes.exs)の結果です。画面への配信はノードを越えて届きますが、これだけでは正しく動きません。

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

ただし、`:global`には上の2つの弱点があります。ほかに、「保存したあとで、データベースから読み直した結果を配る」という直し方も考えられます。こちらは、まだ試していません。

**本への提案:** 20章は、この失敗を中心に組み立てる。「1台で正しかった設計が、2台では壊れる」ことを、QuickPollで体験できる。

## 21章：リリース

`MIX_ENV=prod mix release`で作った配布物を起動して、確かめました。

- `SECRET_KEY_BASE`などの環境変数は、`config/runtime.exs`で起動時に読む
- SQLiteを選んだひな形は、リリースの起動時に、自動でマイグレーションを実行する
- 終了の合図（SIGTERM）を受けると、LiveViewの接続を順に切り、終了コード0で終わる。手元では約30ミリ秒だった

コンテナーのイメージは、まだ作っていません。

## まだ足りないもの

- ログインと権限。いまは、ブラウザーごとの番号で投票者を区別している。別のブラウザーを使えば、もう一度投票できる。締切も、誰でもできる
- PostgreSQLでの確認
- 負荷をかけたときの観測（21章）
- 外部サービスへのHTTPでの通知（16章）
