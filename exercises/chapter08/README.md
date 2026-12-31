# 第8章 ビヘイビアとプロトコル - 演習課題

基礎課題は、「予想する」「直す」「変える」「作る」の順に並んでいます。進むほど、自分で書く量が増えます。
このフォルダーで`elixir ファイル名`のように実行します。解答例は[answers/](answers/)にあります。時間は目安なので、過ぎても気にしないでください。

ヒントは、上から1つずつ開いてください。10分考えて進まなければ、解答例を見て構いません。見たあとで、何も見ずにもう一度書くと身に付きます。

## 基礎課題

### 1. 予想する（5分）

[predict.exs](predict.exs)を読み、実行する前に、3つの結果を紙に書いてください。3つ目は、起こることを文章で書けば十分です。

- できた基準: 同じ`Size.of/1`の呼び出しで、動くコードが変わる理由を言える

<details>
<summary>ヒント1</summary>

どの`defimpl`が選ばれるかは、渡した値の種類で決まります。文字列は`BitString`です。

</details>

<details>
<summary>答えと説明</summary>

見本の出力（`answers/predict.exs`）：

```text
3
2
Protocol.UndefinedError
```

3つ目は、マップ用の`defimpl`がないので失敗します。`Protocol.UndefinedError`は、第4章で`Enum`に文字列を渡したときと同じエラーです。

</details>

### 2. 直す（5分）

[fix.exs](fix.exs)を実行すると、最後の行の呼び出しがエラーになります。直すのは1か所だけです。

直す前に、最後の行だけを消して実行してみてください。今度は、エラーの代わりに、警告が2つ出ます。

見本の出力（`answers/fix.exs`）：

```text
画面: 締め切りました
```

- できた基準: 見本と同じ出力になり、呼び出される前に誤りへ気づけた理由を、`@behaviour`と`@impl`という言葉で言える

<details>
<summary>ヒント1</summary>

`Notifier`が約束している関数と、`ScreenNotifier`が定義した関数の名前を見比べてください。

</details>

### 3. 変える（20分）

[change.exs](change.exs)は、知らせ方を引数で差し替えられます。画面に出さず、ためておく`MemoryNotifier`を足してください。`MemoryNotifier.all/0`で、ためた知らせを新しい順に返します。

ためる場所には、`Process.put(:messages, 値)`と`Process.get(:messages, [])`を使います。いま動いているプロセスだけが使える、小さな入れ物です。

見本の出力（`answers/change.exs`）：

```text
画面: 昼食を締め切りました
["夕食を締め切りました"]
```

- できた基準: 見本と同じ出力になり、`Closing`を1行も変えていない

<details>
<summary>ヒント1</summary>

`Notifier`の約束どおり、`notify/1`は`:ok`を返します。

</details>

### 4. 作る（15分）

金額を持つ構造体`Price`を作り、`"寿司は#{price}"`のように、文字列のなかへ直接書けるようにしてください。

見本の出力（`answers/price.exs`）：

```text
寿司は1200円
```

- できた基準: `Price`に`String.Chars`を実装する前とあとで、何が変わるかを確かめた

<details>
<summary>ヒント1</summary>

`#{}`は、`String.Chars`プロトコルの`to_string/1`を呼びます。

</details>

<details>
<summary>ヒント2</summary>

`defmodule Price`のなかに`defimpl String.Chars do`と書くと、`for:`を省略できます。

</details>

## 発展課題

### 1. 自作の入れ物を、Enumで使えるようにする

票のリストを持つ構造体`Ballot`に`Enumerable`を実装し、`Enum.count/1`と`Enum.frequencies/1`で使えるようにしてください。

見本の出力（`answers/collection.exs`）：

```text
3
%{"カレー" => 1, "寿司" => 2}
```

- できた基準: `reduce/3`以外の関数が`{:error, __MODULE__}`を返している理由を言える

<details>
<summary>ヒント1</summary>

`h Enumerable`で、必要な4つの関数を確かめます。

</details>

<details>
<summary>ヒント2</summary>

`reduce/3`は、`Enumerable.List.reduce/3`に中のリストを渡せば足ります。

</details>

## 基礎ドリル

[基礎ドリル](../drills/README.md)の8番で、ビヘイビアとプロトコルを穴埋めで確かめられます。
