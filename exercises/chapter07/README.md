# 第7章 失敗の扱い方 - 演習課題

基礎課題は、「予想する」「直す」「変える」「作る」の順に並んでいます。進むほど、自分で書く量が増えます。
このフォルダーで`elixir ファイル名`のように実行します。解答例は[answers/](answers/)にあります。時間は目安なので、過ぎても気にしないでください。

ヒントは、上から1つずつ開いてください。10分考えて進まなければ、解答例を見て構いません。見たあとで、何も見ずにもう一度書くと身に付きます。

## 基礎課題

### 1. 予想する（10分）

[predict.exs](predict.exs)を読み、実行する前に、表の「？」を埋めてください。進まなかった段には「実行しない」と書きます。

| 入力 | `to_integer/1` | `check/1` | `parse/1`の戻り値 |
|---|---|---|---|
| `3` | ？ | ？ | ？ |
| `三` | ？ | ？ | ？ |
| `0` | ？ | ？ | ？ |
| `3票` | ？ | ？ | ？ |

- できた基準: 失敗した段の値が、そのまま戻り値になっていることを、表のうえでたどれる

<details>
<summary>ヒント1</summary>

`<-`の左の形に合わなければ、そこで終わり、右側の値がそのまま返ります。

</details>

<details>
<summary>ヒント2</summary>

`Integer.parse("3票")`は、`{3, "票"}`を返します。

</details>

<details>
<summary>答えと説明</summary>

見本の出力（`answers/predict.exs`）：

```text
3 → {:ok, 30}
三 → {:error, :not_a_number}
0 → {:error, :too_small}
3票 → {:error, :not_a_number}
```

| 入力 | `to_integer/1` | `check/1` | `parse/1`の戻り値 |
|---|---|---|---|
| `3` | `{:ok, 3}` | `:ok` | `{:ok, 30}` |
| `三` | `{:error, :not_a_number}` | 実行しない | `{:error, :not_a_number}` |
| `0` | `{:ok, 0}` | `{:error, :too_small}` | `{:error, :too_small}` |
| `3票` | `{:error, :not_a_number}` | 実行しない | `{:error, :not_a_number}` |

</details>

### 2. 直す（15分）

[fix.exs](fix.exs)は、失敗を`{:error, 理由}`で返すつもりのコードです。直す点は、失敗の形がそろっていないことと、最後の判定の2つです。

見本の出力（`answers/fix.exs`）：

```text
{:ok, 1200}
{:error, :not_a_number}
{:error, :not_found}
注文できない
```

- できた基準: 見本と同じ出力になり、最後の`if`が、なぜいつも「注文できる」になったかを言える

<details>
<summary>ヒント1</summary>

直す前の3行の出力を見て、`with`のどの行の値が、そのまま出てきたのかを考えてください。

</details>

<details>
<summary>ヒント2</summary>

失敗の形をそろえる小さな関数を作ります。本文のサンプルコード7-3が見本です。

</details>

<details>
<summary>ヒント3</summary>

結果のタプルは、`if`ではなく`case`で受け取ります。

</details>

### 3. 変える（15分）

[change.exs](change.exs)は、注文の合計を計算します。

1. 出力を変えずに、`total/2`の入れ子の`case`を`with`で書き直す
2. 合計が1000円を超えたら、`{:error, :over_budget}`を返す段を足す

見本の出力（`answers/change.exs`）：

```text
{:ok, 800}
{:error, :not_found}
{:error, :bad_count}
{:error, :over_budget}
```

- できた基準: `total/2`に`{:error, ...}`という文字が出てこない

<details>
<summary>ヒント1</summary>

`{:error, reason} -> {:error, reason}`と書いていた節は、`with`では要りません。

</details>

<details>
<summary>ヒント2</summary>

金額を確かめる小さな関数を、ガードで2つの節に分けて作ります。

</details>

### 4. 作る（20分）

文字列を年齢に変換する`Age.parse/1`を書いてください。

- 0〜120の数なら`{:ok, 年齢}`
- 数でなければ`{:error, :not_a_number}`
- 範囲の外なら`{:error, :out_of_range}`

続けて、失敗したときに例外を投げる`Age.parse!/1`を書きます。

見本の出力（`answers/age.exs`）：

```text
{:ok, 20}
{:error, :not_a_number}
{:error, :not_a_number}
{:error, :out_of_range}
20
```

- できた基準: 見本と同じ出力になり、`parse!/1`が`parse/1`を呼んでいる

<details>
<summary>ヒント1</summary>

`Integer.parse/1`の結果を`case`で分けます。範囲は、ガードの`when age in 0..120`で確かめられます。

</details>

<details>
<summary>ヒント2</summary>

`"20歳"`は、残りの文字が空ではありません。

</details>

## 発展課題

### 1. 失敗した段階がわかる設定の読み込み

`port=4000`と書かれたファイルを読み、解析し、番号の範囲を確かめる`Settings.load/1`を書いてください。失敗したときは、`{:error, {段階, くわしい理由}}`を返します。

見本の出力（`answers/config.exs`）：

```text
{:error, {:read, :enoent}}
{:ok, %{port: 4000}}
{:error, {:decode, "port 4000"}}
{:error, {:check, "abc"}}
```

- できた基準: ファイルがない、形が違う、数でない、の3つを、戻り値だけで見分けられる

<details>
<summary>ヒント1</summary>

段階ごとに関数を分け、それぞれが`{:error, {:read, ...}}`のような値を返すようにします。

</details>

## 基礎ドリル

[基礎ドリル](../drills/README.md)の7番で、失敗の扱い方を穴埋めで確かめられます。
