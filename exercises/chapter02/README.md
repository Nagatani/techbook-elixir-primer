# 第2章 IExとMixで進める開発 - 演習課題

基礎課題は、「予想する」「直す」「変える」「作る」の順に並んでいます。進むほど、自分で書く量が増えます。
このフォルダーで`elixir ファイル名`のように実行します。解答例は[answers/](answers/)にあります。時間は目安なので、過ぎても気にしないでください。

ヒントは、上から1つずつ開いてください。10分考えて進まなければ、解答例を見て構いません。見たあとで、何も見ずにもう一度書くと身に付きます。

## 基礎課題

### 1. 予想する（5分）

IExを起動し、次の4つを順に入力します。Enterを押す前に、表示される値を予想してください。

1. `1 + 2 * 3`
2. `String.upcase("elixir")`
3. `10 / 2`
4. `h String.trim`

できたかどうかは、次の基準で確かめます。

- できた基準: 3の結果が`5`ではないことに気づき、整数がほしいときの関数を`h div`で確かめた

<details>
<summary>ヒント1</summary>

`/`は、割り切れるときも小数を返します。

</details>

<details>
<summary>答えと説明</summary>

1は`7`、2は`"ELIXIR"`、3は`5.0`です。4は、値ではなく`String.trim`の説明が表示されます。

</details>

### 2. 直す（10分）

[fix.exs](fix.exs)には、間違いが2つあります。1つ目を直すまで、2つ目はエラーになりません。

見本の出力（`answers/fix.exs`）：

```text
寿司（2文字）: 3票
```

- できた基準: 見本と同じ出力になり、どちらが動く前のエラーで、どちらが動いてからのエラーかを言える

<details>
<summary>ヒント1</summary>

1つ目は、動く前に見つかるエラーです。`undefined variable`の後ろの名前と、引数の名前を見比べます。

</details>

<details>
<summary>ヒント2</summary>

2つ目は、説明のなかの`Did you mean`に答えがあります。

</details>

### 3. 変える（10分）

本文で作ったプロジェクト`quick_poll`の`label/2`を、0票のときに「まだ投票できます」を添えるように変えてください。先に、doctestの期待する結果を書き換えて`mix test`が失敗することを確かめ、そのあとでコードを直します。

- できた基準: 失敗の表示の`left`と`right`が、それぞれ何を表すかを言える。最後は`mix test`がすべて通る

### 4. 作る（20分）

`mix new greeting`でプロジェクトを作り、名前を受け取って挨拶を返す`Greeting.hello/1`を書いてください。使い方の例を`@doc`に書き、doctestで確かめます。

見本の出力（`answers/greeting.exs`）：

```text
こんにちは、花子さん
```

- できた基準: 見本と同じ挨拶が返り、`mix test`でdoctestが1件以上通る。生成された例は、消すか書き換えてある

<details>
<summary>ヒント1</summary>

`mix new`が作った`lib/greeting.ex`と`test/greeting_test.exs`の両方に、`hello/0`の例が入っています。

</details>

<details>
<summary>ヒント2</summary>

`doctest Greeting`の行があれば、`iex>`で始まる例が自動でテストになります。

</details>

<details>
<summary>答えと説明</summary>

解答例は、モジュールの中身だけを、そのまま実行できるスクリプトにしたものです。

</details>

## 発展課題

### 1. 文書を読んで、例を増やす

`h`を使って`String`モジュールの関数を3つ調べ、それぞれの使い方を、自分のプロジェクトのdoctestにしてください。

- できた基準: `mix test`で、doctestが3件増えている
