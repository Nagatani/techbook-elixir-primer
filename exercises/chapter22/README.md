# 第22章 Erlang/OTPを読み解く - 演習課題

基礎課題は、「予想する」「直す」「変える」「作る」の順に並んでいます。進むほど、自分で書く量が増えます。
このフォルダーで`elixir ファイル名`のように実行します。解答例は[answers/](answers/)にあります。時間は目安なので、過ぎても気にしないでください。

ヒントは、上から1つずつ開いてください。10分考えて進まなければ、解答例を見て構いません。見たあとで、何も見ずにもう一度書くと身に付きます。

## 基礎課題

### 1. 予想する（10分）

[predict.erl](predict.erl)の2つの関数を、紙のうえでElixirに書き直してください。続けて、[predict.exs](predict.exs)のア〜ウの結果を予想します。

- できた基準: `;`と`.`、大文字と小文字の役割を、自分の言葉で言える

<details>
<summary>ヒント1</summary>

`;`は「または」、`.`は「おしまい」です。

</details>

<details>
<summary>ヒント2</summary>

`none`は、小文字で始まるのでアトムです。

</details>

<details>
<summary>答えと説明</summary>

見本の出力（`answers/predict.exs`）：

```text
ア: 1
イ: 10
ウ: :none
```

Elixirで書くと、次のようになります。

```elixir
def a(list) do
  [first | _] = :lists.sort(list)
  first
end

def b({:ok, n}) when n > 0, do: n * 2
def b(_), do: :none
```

</details>

### 2. 直す（15分）

[fix.exs](fix.exs)を実行すると、読み込んでいる[fix.erl](fix.erl)の警告と、エラーが表示されます。間違いは2つあります。1つ目を直すと、別のエラーに変わります。

見本の出力（`answers/fix.exs`）：

```text
寿司: 3票
```

- できた基準: 見本と同じ出力になり、2つの間違いが、なぜElixirでは起こりにくいかを言える

<details>
<summary>ヒント1</summary>

`votes`と`Votes`は、Erlangでは別のものです。小文字で始まるほうは、何を表すでしょうか。

</details>

<details>
<summary>ヒント2</summary>

Erlangの変数は、一度値が決まると変えられません。2回目の`Text = ...`は、値が同じかどうかの確認になります。

</details>

### 3. 変える（25分）

[change.erl](change.erl)に、いちばん票の多い選択肢を返す`top/1`を足し、[change.exs](change.exs)から呼び出してください。

見本の出力（`answers/change.exs`）：

```text
6
寿司
```

- できた基準: 見本と同じ出力になる。先にElixirで書いたものと、1行ずつ対応を示せる

<details>
<summary>ヒント1</summary>

先にElixirで書きます。「いまのところの1番」を引数に持つ再帰にすると、Erlangへ直しやすくなります。

</details>

<details>
<summary>ヒント2</summary>

外から呼ぶ関数は、`-export([total/1, top/1]).`のように並べます。

</details>

### 4. 作る（30分）

`sample-code/chapter22/22-02/poll_server.erl`を写し、投票を締め切る`close/0`を加えてください。締め切ったあとの投票には、`{error, closed}`を返します。

解答例では、名前が重ならないように、モジュール名を`closing`に変えています。

見本の出力（`answers/closing.exs`）：

```text
:ok
:ok
{:error, :closed}
```

- できた基準: 見本と同じ出力になり、足した節の終わりが`;`か`.`かを、理由と一緒に言える

<details>
<summary>ヒント1</summary>

状態のマップに、`status => open`を足します。

</details>

<details>
<summary>ヒント2</summary>

締め切ったあとかどうかは、引数のパターンの`#{status := closed} = State`で分けられます。この節は、先に書きます。

</details>

## 発展課題

### 1. 落ちた記録から、失敗を再現する

`sample-code/chapter22/22-04/sys_messages.exs`の`Counter`に、`{:add, "3"}`を送って落としてください。表示された記録から、理由、場所、最後のメッセージ、状態の4つを書き出します。

- できた基準: 書き出した値を使い、`Counter.handle_call/3`を直接呼び出して、同じ失敗を再現できる

### 2. 段階を1つ増やす

`sample-code/chapter22/22-05/poll_flow.exs`に、締め切ったあと、決めた時間だけ取り消せる「猶予中」の段階を加えてください。

- できた基準: 猶予中に取り消すと受付中へ戻り、時間が過ぎると締め切り後へ進む

### 3. Erlangの文書を読む

[Erlangの`queue`の文書](https://www.erlang.org/doc/apps/stdlib/queue.html)から関数を3つ選び、例をElixirに書き直して動かしてください。

- できた基準: `{value, 要素}`のような戻り値を、Elixirのパターンで受け取れている
