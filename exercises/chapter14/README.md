# 第14章 ExUnitによるテスト - 演習課題

テストの表示には、毎回変わる番号と時間が入ります。見本の出力には、件数を表す最後の`Result:`の行だけを載せています。

基礎課題は、「予想する」「直す」「変える」「作る」の順に並んでいます。進むほど、自分で書く量が増えます。
このフォルダーで`elixir ファイル名`のように実行します。解答例は[answers/](answers/)にあります。時間は目安なので、過ぎても気にしないでください。

ヒントは、上から1つずつ開いてください。10分考えて進まなければ、解答例を見て構いません。見たあとで、何も見ずにもう一度書くと身に付きます。

## 基礎課題

### 1. 予想する（5分）

次の3つの`assert`が、成功するか、失敗するかを予想してください。`poll`は`%{title: "昼食", votes: %{}}`です。

1. `assert %{} = poll`
2. `assert poll == %{title: "昼食"}`
3. `assert {:ok, _} = {:error, :closed}`

できたかどうかは、次の基準で確かめます。

- できた基準: `==`と`=`のどちらを使うかを、確かめたいことから選べる

<details>
<summary>ヒント1</summary>

`=`は形が合うかを、`==`は全体が同じかを確かめます。

</details>

<details>
<summary>答えと説明</summary>

- 1は成功する。`%{}`は、どのマップにも合う
- 2は失敗する。`votes`のキーがあるので、同じ値ではない
- 3は失敗する。1つ目の`:ok`と`:error`が違う

</details>

### 2. 直す（15分）

[fix.exs](fix.exs)は、2件のテストがどちらも失敗します。`Poll`の動きは正しいので、直すのはテストのほうです。

見本の出力（`answers/fix.exs`）：

```text
Result: 2 passed
```

- できた基準: 2件とも成功し、失敗の表示の`left`と`right`から、それぞれの原因を説明できる

<details>
<summary>ヒント1</summary>

1件目は、`left`が空のマップです。`Poll.vote/3`の戻り値は、どこへ行ったのでしょうか。

</details>

<details>
<summary>ヒント2</summary>

2件目は、`left`に実際の戻り値が表示されています。実行の前に出る型の警告も、「この2つは決して同じにならない」と教えてくれています。

</details>

### 3. 変える（15分）

[change.exs](change.exs)は、`Process.sleep/1`で100ミリ秒待ってから結果を確かめています。

1. `assert_receive`で、`{:added, 3}`という知らせを待つ形に変える
2. 起動を`start_supervised!/1`に変え、後片付けを任せる
3. 3と4を続けて足し、2つの知らせを確かめるテストを加える

見本の出力（`answers/change.exs`）：

```text
Result: 2 passed
```

- できた基準: 2件とも成功し、`Process.sleep/1`がなくなっている

<details>
<summary>ヒント1</summary>

`Counter`に渡す`reporter`は、知らせの宛先です。テストのなかの`self()`を渡します。

</details>

<details>
<summary>ヒント2</summary>

子の指定は、`{Counter, self()}`と書きます。

</details>

### 4. 作る（20分）

第7章の演習で書いた`Age.parse/1`のテストを書いてください。次の3つに分けます。

- 範囲の両端の`"0"`と`"120"`を受け入れる
- 範囲の1つ外の`"-1"`と`"121"`を断る
- 数でない文字を断る

見本の出力（`answers/age_test.exs`）：

```text
Result: 3 passed
```

- できた基準: 3件とも成功する。`0..120`を`0..119`に変えると、決まった1件だけが失敗する

<details>
<summary>ヒント1</summary>

`describe "parse/1" do`のなかに、3つの`test`を並べます。

</details>

## 発展課題

### 1. 再起動を、待ち時間に頼らずに確かめる

プロセスを強制終了し、新しいプロセスに置き換わることを、`Process.sleep/1`を使わずに確かめるテストを書いてください。

見本の出力（`answers/restart_test.exs`）：

```text
Result: 1 passed
```

- できた基準: 20回続けて実行しても、失敗しない

<details>
<summary>ヒント1</summary>

起動するたびに、自分のPIDをテストへ知らせるようにします。

</details>

<details>
<summary>ヒント2</summary>

終わったことは、`Process.monitor/1`の知らせで待ちます。

</details>
