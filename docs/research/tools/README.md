# プロセスを目で見る道具

プロセスは画面に現れないので、動きを想像しにくいものです。`See`モジュールは、メッセージの流れ、監視ツリー、混んでいるプロセスを表示します。Elixirだけで動き、ライブラリは要りません。

学習用です。トレースは動作を遅くするので、本番のノードでは使いません。

## 使い方

IExで読み込んで使います。

```bash
cd docs/research/tools
iex -r lib/see.exs
```

| 関数 | 動作 |
|---|---|
| `See.messages(fn -> ... end)` | 関数を実行し、その間のメッセージ、起動、終了を記録する |
| `See.messages(fun, also: [counter: pid])` | 先に起動してあるプロセスも、名前を付けて記録に含める |
| `See.print(events)` | 記録を文章で表示する |
| `See.mermaid(events)` | 記録をMermaidの図にする。`IO.puts`で表示し、GitHubやMermaid Live Editorに貼る |
| `See.tree(supervisor)` | 監視ツリーを表示する |
| `See.top(:message_queue_len)` | 手紙がたまっているプロセスを、多い順に表示する。`:memory`と`:reductions`も選べる |

自分で書いたコードを`See.messages`に渡すのが、いちばん勉強になります。**先に図を紙に描いてから**、結果と比べてください。

## 例1：castとcall

[02_call_and_cast.exs](examples/02_call_and_cast.exs)の結果です。`cast`には返事の矢印がなく、`call`にはあります。

```mermaid
sequenceDiagram
  participant main
  participant P1
  Note over main: P1 を起動
  P1-)main: 起動完了
  main-)P1: cast {:vote, "カレー"}
  main-)P1: cast {:vote, "寿司"}
  main-)P1: call :votes
  P1-)main: 返事 %{"カレー" => 1, "寿司" => 1}
  Note over main: 終了（:normal）
```

## 例2：同時に動くTask

[03_parallel_tasks.exs](examples/03_parallel_tasks.exs)の結果です。30、10、20ミリ秒かかる仕事を、この順に頼みました。返事は、早く終わった順に届きます。`Task.await_many/1`が、頼んだ順に並べ直します。

```mermaid
sequenceDiagram
  participant main
  participant P1
  participant P2
  participant P3
  Note over main: P1 を起動
  main-)P1: 仕事を渡す
  Note over main: P2 を起動
  main-)P2: 仕事を渡す
  Note over main: P3 を起動
  main-)P3: 仕事を渡す
  P2-)main: 返事 10
  Note over P2: 終了（:normal）
  P3-)main: 返事 20
  Note over P3: 終了（:normal）
  P1-)main: 返事 30
  Note over P1: 終了（:normal）
  Note over main: 終了（:normal）
```

## 例3：更新が失われる瞬間

[04_lost_update.exs](examples/04_lost_update.exs)の結果です。2つのTaskが、どちらも書き込みの前に0を読んでいます。

```
main が P2 を起動
main -> P2: 仕事を渡す
main が P3 を起動
main -> P3: 仕事を渡す
P2 -> counter: call {:get, fn}
P3 -> counter: call {:get, fn}
counter -> P2: 返事 0
counter -> P3: 返事 0
P2 -> counter: call {:update, fn}
P3 -> counter: call {:update, fn}
counter -> P2: 返事 :ok
counter -> P3: 返事 :ok
P2 -> main: 返事 :ok
P2 が終了（:normal）
P3 -> main: 返事 :ok
P3 が終了（:normal）
main が終了（:normal）
2回足した結果: 1
```

## 例4：監視ツリー

[05_supervision_tree.exs](examples/05_supervision_tree.exs)の結果です。`room_a`を落とすと、`room_a`のpidだけが変わります。

```
はじめの状態
App [supervisor]
  Jobs [supervisor] #PID<0.114.0>
  Rooms [supervisor] #PID<0.115.0>
    room_a [worker] #PID<0.116.0>
    room_b [worker] #PID<0.117.0>

room_a を落としたあと
App [supervisor]
  Jobs [supervisor] #PID<0.114.0>
  Rooms [supervisor] #PID<0.115.0>
    room_a [worker] #PID<0.118.0>
    room_b [worker] #PID<0.117.0>
```

## ほかの例

- [01_send_and_reply.exs](examples/01_send_and_reply.exs): `send`と`receive`だけのやり取り
- [06_find_busy_process.exs](examples/06_find_busy_process.exs): 手紙がたまったプロセスを見つける
- [07_crash_and_link.exs](examples/07_crash_and_link.exs): リンクとモニターで、異常終了の伝わり方を比べる

## 読むときの注意

- 矢印は送った時点を表す。受け取って処理した時点ではない
- 異なるプロセスの出来事は、実行するたびに順番が変わることがある
- `起動完了`は、GenServerなどが起動したことを親に伝える内部の知らせである

## ほかの道具

| 道具 | 向いていること |
|---|---|
| Observer（`:observer.start()`） | 動いているVM全体を画面で眺める |
| [Livebook](https://livebook.dev/)の[Kino.Process](https://kino.hexdocs.pm/Kino.Process.html) | 監視ツリーとメッセージを、ノートの中に図で表示する |
| Phoenix LiveDashboard | 動いているWebアプリケーションを、ブラウザーで観測する |

このツールは、ライブラリを入れずにすぐ試せることと、出力を本の図の下書きに使えることを狙って作りました。
