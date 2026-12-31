# 第17章 PlugとPhoenixの基礎 - 演習課題

完成形のプロジェクトを写し、この章の演習で使うファイルを重ねてから始めます。リポジトリの一番上のフォルダーで、次のように実行してください。

```bash
cp -R sample-code/quick_poll ~/quick_poll_17
cp -R exercises/chapter17/quick_poll/ ~/quick_poll_17/
cd ~/quick_poll_17
mix setup
```

ファイルを直したら、課題の番号を付けてテストを実行します。はじめは失敗し、できたら通ります。

```bash
MIX_ENV=test mix test test/exercises --only task3
```

解答例は、[answers/quick_poll.patch](answers/quick_poll.patch)にあります。行の先頭の`+`が足した行、`-`が消した行です。

基礎課題は、「予想する」「直す」「変える」「作る」の順に並んでいます。進むほど、自分で書く量が増えます。
時間は目安なので、過ぎても気にしないでください。

ヒントは、上から1つずつ開いてください。10分考えて進まなければ、次のヒントや答えを見て構いません。見たあとで、何も見ずにもう一度書くと身に付きます。

## 基礎課題

### 1. 予想する（10分）

`mix phx.server`で起動し、`curl -i`で次の4つを開きます。返ってくる番号（ステータス）を、先に予想してください。

| 開く場所 | 予想 | 結果 |
|---|---|---|
| `/` | | |
| `/api/polls/abc` | | |
| `/polls/abc` | | |
| `/nothing` | | |

- できた基準: 4つについて、`router.ex`のどの行が受け持ったかを指させる

<details>
<summary>ヒント1</summary>

`abc`という投票はありません。JSONを返す道と、画面を返す道で、ないときの扱いが違います。

</details>

<details>
<summary>答えと説明</summary>

- `/`は200。一覧の画面が返る
- `/api/polls/abc`は404。コントローラーが`{"error":"not_found"}`を返す
- `/polls/abc`は302。LiveViewの`mount/3`が、一覧へ移動させる
- `/nothing`は404。合う行がないので、コントローラーまで届かない

</details>

### 2. 直す（10分）

`examples/fix_plug.exs`は、合言葉のない人を断るPlugです。ところが、断ったはずの依頼が最後まで進み、エラーになります。1か所だけ直してください。

```bash
MIX_ENV=test mix run --no-start examples/fix_plug.exs
```

見本の出力（`examples/fix_plug.exs`）：

```text
/?password=himitsu → 200 ようこそ
/ → 403 入れません
```

- できた基準: 見本と同じ出力になり、`send_resp/3`だけでは止まらない理由を言える

<details>
<summary>ヒント1</summary>

`send_resp/3`も、`conn`を受け取って返す関数です。返したあと、`conn`はどこへ流れるでしょうか。

</details>

<details>
<summary>ヒント2</summary>

後ろのPlugへ進まないようにする関数は、`h Plug.Conn.halt`で調べられます。

</details>

### 3. 変える（15分）

`/api/polls/:id`が返すJSONに、票の合計`"total"`を足してください。先に`mix test`を実行し、足したあとに、もとからあるテストの1つが失敗することも確かめます。失敗したテストは、新しい約束に合わせて直します。

- できた基準: `--only task3`のテストと、もとからあるテストがすべて通る

<details>
<summary>ヒント1</summary>

結果を組み立てているのは、`PollController`の`show/2`です。

</details>

<details>
<summary>ヒント2</summary>

票は、投票者をキーにしたマップの`poll.votes`に入っています。1人1票なので、`map_size/1`で数えられます。

</details>

### 4. 作る（30分）

処理にかかった時間を、`x-response-time`というヘッダーに入れるPlugを書いてください。値は、`123us`のようにマイクロ秒で表します。すべての依頼が通るように、`endpoint.ex`の`plug Plug.RequestId`の前に置きます。

- できた基準: `--only task4`のテストが通り、`curl -i`でヘッダーが見える

<details>
<summary>ヒント1</summary>

第17章の`VoterId`と同じように、`init/1`と`call/2`を持つモジュールにします。

</details>

<details>
<summary>ヒント2</summary>

かかった時間は、レスポンスを送る直前にならないとわかりません。`register_before_send/2`に、そのとき呼んでほしい関数を渡します。

</details>

<details>
<summary>ヒント3</summary>

時間は`System.monotonic_time/0`で測り、`System.convert_time_unit/3`で単位を直します。

</details>

## 発展課題

### 1. 投票の一覧を返すJSON API

`GET /api/polls`で、最近の投票の題名とIDを返してください。データの取り出しは、画面と同じ`QuickPoll.list_recent/0`を使います。

- できた基準: 画面とAPIのどちらにも、データベースを直接読むコードがない
