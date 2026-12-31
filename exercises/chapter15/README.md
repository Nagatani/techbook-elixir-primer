# 第15章 型と静的解析 - 演習課題

基礎課題は、「予想する」「直す」「変える」「作る」の順に並んでいます。進むほど、自分で書く量が増えます。
このフォルダーで`elixir ファイル名`のように実行します。解答例は[answers/](answers/)にあります。時間は目安なので、過ぎても気にしないでください。

ヒントは、上から1つずつ開いてください。10分考えて進まなければ、解答例を見て構いません。見たあとで、何も見ずにもう一度書くと身に付きます。

## 基礎課題

### 1. 予想する（10分）

次の3つの関数のうち、コンパイラーが警告するのはどれでしょうか。

```elixir
def a, do: String.length(3)

def b(flag) do
  value = if flag, do: 1, else: "1"
  value + 1
end

def c(params), do: params["count"] + 1
```

- できた基準: 警告されない2つについて、「失敗しない」のではなく「失敗すると言い切れない」と説明できる

<details>
<summary>ヒント1</summary>

コンパイラーが警告するのは、必ず失敗すると言い切れるときだけです。

</details>

<details>
<summary>答えと説明</summary>

警告されるのは`a`だけです。`String.length/1`に整数を渡せば、必ず失敗します。`b`は`flag`によっては成功し、`c`は`params`の中身がわからないので、どちらも警告されません。

</details>

### 2. 直す（15分）

[fix.exs](fix.exs)を実行すると、警告が2つ出ます。警告の「実際の型」と「期待する型」を見比べて直してください。

見本の出力（`answers/fix.exs`）：

```text
12票
まだ票がない
```

- できた基準: 警告が1つも出ず、見本と同じ出力になる

<details>
<summary>ヒント1</summary>

`incompatible types`のほうは、`given types`と`expected one of`を見比べます。フォームから届くのは、いつも文字列です。

</details>

<details>
<summary>ヒント2</summary>

`redundant`のほうは、上の節がすべての整数に合っています。

</details>

### 3. 変える（15分）

[change.exs](change.exs)の`Poll`に、構造体の型`t()`と、3つの関数の`@spec`を足してください。

見本の出力（`answers/change.exs`）：

```text
1
```

- できた基準: 出力が変わらず、`@spec`だけを読んで、関数の使い方を人に説明できる

<details>
<summary>ヒント1</summary>

型の名前は、`@type t :: %Poll{...}`と書きます。項目ごとに型を書きます。

</details>

<details>
<summary>ヒント2</summary>

0以上の整数は、`non_neg_integer()`です。

</details>

### 4. 作る（20分）

外から届いたJSONの文字列を受け取り、票の数を返す`Import.votes/1`を、`@spec`を付けて書いてください。

- `{"votes": 3}`なら`{:ok, 3}`
- 数でなければ`{:error, :bad_shape}`
- JSONとして読めなければ`{:error, :bad_json}`

見本の出力（`answers/import.exs`）：

```text
{:ok, 3}
{:error, :bad_shape}
{:error, :bad_json}
```

- できた基準: 見本と同じ出力になり、`votes`が整数だとわかる場所がどこかを指させる

<details>
<summary>ヒント1</summary>

`JSON.decode/1`は、`{:ok, 値}`か`{:error, 理由}`を返します。

</details>

<details>
<summary>ヒント2</summary>

ガードの`when is_integer(n)`が、型を確かめる場所になります。

</details>

## 発展課題

### 1. CredoとDialyzerの指摘を分類する

第14章までに自分で書いたプロジェクトへCredoとDialyzerを導入し、指摘を「直す」「直さない」「あとで決める」の3つに分けてください。

- できた基準: 「直さない」にした指摘に、理由を1文ずつ書いてある
