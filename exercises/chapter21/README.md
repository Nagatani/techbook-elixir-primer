# 第21章 リリースと観測 - 演習課題

基礎課題は、「予想する」「直す」「変える」「作る」の順に並んでいます。進むほど、自分で書く量が増えます。
このフォルダーで`elixir ファイル名`のように実行します。解答例は[answers/](answers/)にあります。時間は目安なので、過ぎても気にしないでください。

ヒントは、上から1つずつ開いてください。10分考えて進まなければ、解答例を見て構いません。見たあとで、何も見ずにもう一度書くと身に付きます。

## 基礎課題

### 1. 予想する（10分）

リリースを1つ作り、2台の機械に配ります。次の3つのうち、機械ごとに違う値を使えるのはどれでしょうか。

1. `config/config.exs`に書いた`System.get_env("TITLE")`
2. `config/runtime.exs`に書いた`System.get_env("TITLE")`
3. モジュールの一番上に書いた`@title System.get_env("TITLE")`

できたかどうかは、次の基準で確かめます。

- できた基準: 3つについて、いつ、どの機械で読まれるかを言える

<details>
<summary>ヒント1</summary>

`@title`の行が計算されるのは、コンパイルするときです。

</details>

<details>
<summary>答えと説明</summary>

使えるのは2だけです。1と3は、リリースを作った機械で読まれ、その値で固まります。

</details>

### 2. 直す（5分）

[fix.exs](fix.exs)は、環境変数を決めないと動くのに、決めると失敗します。手元では動き、本番だけで落ちる不具合の、よくある形です。

見本の出力（`answers/fix.exs`）：

```text
決めないとき: 4001
5000にしたとき: 5001
```

- できた基準: 見本と同じ出力になり、決めないときに気づけなかった理由を言える

<details>
<summary>ヒント1</summary>

`System.get_env/1`が返す値の種類は、いつも同じです。

</details>

### 3. 変える（25分）

`sample-code/quick_poll/`を別のフォルダーに写し、リリースを作って起動してください。2回目は、作り直さずに`PORT`だけを変えて起動します。

```bash
MIX_ENV=prod mix release
export SECRET_KEY_BASE=$(mix phx.gen.secret)
export DATABASE_PATH=/tmp/quick_poll_exercise.db
export PHX_SERVER=true
PORT=4001 _build/prod/rel/quick_poll/bin/quick_poll start
```

- できた基準: `curl -i http://localhost:4001/`が200を返し、`PORT=4002`でも、作り直さずに起動できる

<details>
<summary>ヒント1</summary>

足りない環境変数があると、起動をやめて名前を表示します。最後まで読んでください。データベースの表は、リリースの起動時に自動で作られます。

</details>

<details>
<summary>ヒント2</summary>

止めるときは、起動したターミナルで`Ctrl`+`C`を2回押します。

</details>

<details>
<summary>ヒント3</summary>

終わったら、`/tmp/quick_poll_exercise.db`と、写したフォルダーを消します。

</details>

### 4. 作る（25分）

メッセージが多くたまっているプロセスを、上位から順に返す`Busy.top/1`を書いてください。戻り値は、`{登録した名前, たまっている数}`のリストです。

確かめるために、受け取らないプロセスを2つ起動し、`:slow`と`:slower`という名前を付けて、30通と300通を送っておきます。

見本の出力（`answers/busiest.exs`）：

```text
[slower: 300, slow: 30]
```

- できた基準: 見本と同じ出力になり、調べている間に終わったプロセスがあっても落ちない

<details>
<summary>ヒント1</summary>

すべてのプロセスは`Process.list/0`で、くわしい情報は`Process.info(pid, [:registered_name, :message_queue_len])`で得られます。

</details>

<details>
<summary>ヒント2</summary>

すでに終わったプロセスでは、`Process.info/2`が`nil`を返します。

</details>

## 発展課題

### 1. 最初に限界を迎える場所を探す

`sample-code/quick_poll/`の`examples/find_bottleneck.exs`を元に、同時に投票する人数を増やし、所要時間の中央値と最大値を記録してください。

- できた基準: 人数と時間の表があり、最初に詰まった場所と、それを直す案を1つ書いた
