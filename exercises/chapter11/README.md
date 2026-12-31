# 第11章 リンクとスーパーバイザー - 演習課題

基礎課題は、「予想する」「直す」「変える」「作る」の順に並んでいます。進むほど、自分で書く量が増えます。
このフォルダーで`elixir ファイル名`のように実行します。解答例は[answers/](answers/)にあります。時間は目安なので、過ぎても気にしないでください。

ヒントは、上から1つずつ開いてください。10分考えて進まなければ、解答例を見て構いません。見たあとで、何も見ずにもう一度書くと身に付きます。

## 基礎課題

### 1. 予想する（10分）

[predict.exs](predict.exs)では、3つの子を`:db`、`:server`、`:screen`の順に並べます。実行する前に、起動し直されるものを書いてください。

| 戦略 | 落ちたもの | 起動し直されるもの |
|---|---|---|
| `:one_for_one` | `:db` | ？ |
| `:rest_for_one` | `:server` | ？ |
| `:one_for_all` | `:screen` | ？ |

- できた基準: `:rest_for_one`で`:db`が落ちた場合も、実行せずに答えられる

<details>
<summary>ヒント1</summary>

`:rest_for_one`の「rest」は、一覧でその後ろにある残り、という意味です。

</details>

<details>
<summary>答えと説明</summary>

見本の出力（`answers/predict.exs`）：

```text
one_for_oneでdbが落ちた: [:db]
rest_for_oneでserverが落ちた: [:server, :screen]
one_for_allでscreenが落ちた: [:db, :server, :screen]
```

`:rest_for_one`で`:db`が落ちた場合は、後ろの2つも合わせて、3つとも起動し直されます。

</details>

### 2. 直す（10分）

[fix.exs](fix.exs)では、落としたあとの`Counter.add/1`が失敗します。落ちたあとも使えるように、起動のしかたを直してください。

見本の出力（`answers/fix.exs`）：

```text
はじめ: 5
落ちたあと: 1
```

- できた基準: 見本と同じ出力になり、「落ちたあと」が`6`ではなく`1`になる理由を言える

<details>
<summary>ヒント1</summary>

エラーの`no process`は、相手がいないという意味です。落ちたあと、誰が起動し直すのでしょうか。

</details>

<details>
<summary>ヒント2</summary>

`Supervisor.start_link/2`に、見張る相手の一覧を渡します。

</details>

### 3. 変える（15分）

[change.exs](change.exs)の監視役に、`max_restarts: 1`を付け、`Counter`を2回続けて落としてください。1回落とすたびに、監視役が生きているかを`Process.alive?/1`で表示します。最後に、監視役が終わった理由を受け取ります。

見本の出力（`answers/change.exs`）：

```text
1回落としたあと: 監視役はtrue
2回落としたあと: 監視役はfalse
監視役が終わった: :shutdown
```

- できた基準: 見本と同じ出力になり、2回目に監視役まで終わる理由を言える

<details>
<summary>ヒント1</summary>

監視役が終わったときにスクリプトまで終わらないように、先に`Process.flag(:trap_exit, true)`を呼びます。

</details>

<details>
<summary>ヒント2</summary>

終わった知らせは、`{:EXIT, 相手, 理由}`という形で届きます。

</details>

### 4. 作る（30分）

ときどき落ちるGenServerを監視下に置き、起動と仕事の記録を集めてください。

- 起動するたびに、`:started`を記録する役へ送る
- 番号の付いた仕事を1番から7番まで頼む。終わったら`{:done, 番号}`を送る
- 毎回同じ結果になるように、確率ではなく、3で割り切れる番号の仕事で落とす

見本の出力（`answers/flaky.exs`）：

```text
[
  :started,
  {:done, 1},
  {:done, 2},
  :started,
  {:done, 4},
  {:done, 5},
  :started,
  {:done, 7}
]
```

- できた基準: 記録に`:started`が3回現れ、落ちた仕事の番号だけが抜けている

<details>
<summary>ヒント1</summary>

記録する役の宛先は、`{Flaky, self()}`と書いて、`start_link/1`の引数で渡します。

</details>

<details>
<summary>ヒント2</summary>

届いたメッセージを集める関数は、本文のサンプルコード11-4の`Count`が参考になります。

</details>

## 発展課題

### 1. 2段の監視ツリーで、上に広がる様子を見る

`max_restarts: 1`の監視役を、別の監視役の下に置いてください。いちばん下の子を2回落とし、内側の監視役が、2回目に新しいものへ置き換わることを確かめます。

見本の出力（`answers/two_levels.exs`）：

```text
1回目: 内側の監視役は同じか true
2回目: 内側の監視役は同じか false
外側の監視役は生きているか true
```

- できた基準: 外側の監視役が生き続けている理由を言える

<details>
<summary>ヒント1</summary>

内側の監視役には`name:`を付け、`Process.whereis/1`でPIDを比べます。

</details>

## 基礎ドリル

[基礎ドリル](../drills/README.md)の11番で、リンクとスーパーバイザーを穴埋めで確かめられます。
