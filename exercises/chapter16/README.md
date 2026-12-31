# 第16章 ライブラリ・Erlang資産・マクロ - 演習課題

基礎課題は、「予想する」「直す」「変える」「作る」の順に並んでいます。進むほど、自分で書く量が増えます。
このフォルダーで`elixir ファイル名`のように実行します。解答例は[answers/](answers/)にあります。時間は目安なので、過ぎても気にしないでください。

ヒントは、上から1つずつ開いてください。10分考えて進まなければ、解答例を見て構いません。見たあとで、何も見ずにもう一度書くと身に付きます。

## 基礎課題

### 1. 予想する（5分）

[predict.exs](predict.exs)を読み、実行する前に、ア〜エの結果を紙に書いてください。

- できた基準: ウとエの違いを、「どの桁まで上がってよいか」という言葉で言える

<details>
<summary>ヒント1</summary>

`"abc"`は文字列、`~c"abc"`は文字リストです。

</details>

<details>
<summary>ヒント2</summary>

`~>`は、書いた最後の桁の1つ左を固定します。

</details>

<details>
<summary>答えと説明</summary>

見本の出力（`answers/predict.exs`）：

```text
ア: false
イ: [3, 2, 1]
ウ: true
エ: false
```

- ア: 見た目は同じでも、種類の違う値である
- ウ: `~> 1.2`は、2.0より前なら認める
- エ: `~> 1.2.0`は、1.3より前だけを認める

</details>

### 2. 直す（10分）

[fix.exs](fix.exs)は、Erlangの関数に渡す値、または受け取る値の種類を間違えています。

見本の出力（`answers/fix.exs`）：

```text
cba
true
```

- できた基準: 見本と同じ出力になり、文字列と文字リストのどちらが必要かを、エラーから判断できる

<details>
<summary>ヒント1</summary>

`:lists`モジュールの関数が受け取るのは、リストです。

</details>

<details>
<summary>ヒント2</summary>

数を文字列にする関数は、`integer_to_list`のほかに、`integer_to_binary`もあります。Elixirの文字列はバイナリです。

</details>

### 3. 変える（20分）

[change.exs](change.exs)は、待ち行列をリストで持っています。末尾に足すたびに全体をコピーするので、長くなると遅くなります。使う側を変えずに、Erlangの`:queue`で書き直してください。

見本の出力（`answers/change.exs`）：

```text
花子
太郎
:empty
```

- できた基準: 見本と同じ出力になり、`Line`モジュールの外を1行も変えていない

<details>
<summary>ヒント1</summary>

IExで`h :queue.in`と`h :queue.out`を調べます。

</details>

<details>
<summary>ヒント2</summary>

`:queue.out/1`は、`{{:value, 要素}, 残り}`か`{:empty, 残り}`を返します。

</details>

### 4. 作る（20分）

次のJSONを標準の`JSON`モジュールで読み、題名と、選択肢ごとの票を表示してください。

```json
{"title": "昼食", "options": [
  {"label": "寿司", "votes": 3},
  {"label": "カレー", "votes": 1}
]}
```

見本の出力（`answers/json.exs`）：

```text
昼食
  寿司: 3票
  カレー: 1票
```

- できた基準: 見本と同じ出力になり、外から来たキーをアトムに変換していない

<details>
<summary>ヒント1</summary>

`~s(...)`で囲むと、文字列のなかの`"`をそのまま書けます。

</details>

<details>
<summary>ヒント2</summary>

読み取った結果のキーは、文字列です。パターンも`%{"label" => label}`のように書きます。

</details>

## 発展課題

### 1. 公開されているAPIから読む

`Req`を使い、公開されているAPIからJSONを取得して、必要な項目だけを表示してください。通信に失敗した場合も、`{:error, 理由}`として扱います。

- できた基準: ネットワークを切って実行しても、理由を表示して終わる

### 2. マクロと関数を比べる

処理を実行し、「書かれたコード」と結果を組にして返すマクロを書いてください。同じことを関数で書いた場合に、何ができなくなるかを比べます。

見本の出力（`answers/measure.exs`）：

```text
{"名前はわからない", 55}
{"Enum.sum(1..10)", 55}
```

- できた基準: マクロにする理由を1文で言える。理由がなければ関数にする、と判断できる

<details>
<summary>ヒント1</summary>

`Macro.to_string/1`で、受け取ったコードを文字列にできます。

</details>
