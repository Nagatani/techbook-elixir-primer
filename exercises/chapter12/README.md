# 第12章 アプリケーションと監視ツリー - 演習課題

基礎課題は、「予想する」「直す」「変える」「作る」の順に並んでいます。進むほど、自分で書く量が増えます。
このフォルダーで`elixir ファイル名`のように実行します。解答例は[answers/](answers/)にあります。時間は目安なので、過ぎても気にしないでください。

ヒントは、上から1つずつ開いてください。10分考えて進まなければ、解答例を見て構いません。見たあとで、何も見ずにもう一度書くと身に付きます。

## 基礎課題

### 1. 予想する（5分）

[predict.exs](predict.exs)は、3つの子を順に起動し、すぐに全体を止めます。実行する前に、「起動」と「終了」の6行の順番を書いてください。

- できた基準: 終わる順番が逆になる理由を、「頼る」「頼られる」という言葉で言える

<details>
<summary>ヒント1</summary>

「投票」が動いている間は、「台帳」が必要です。先に止めてよいのは、どちらでしょうか。

</details>

<details>
<summary>答えと説明</summary>

見本の出力（`answers/predict.exs`）：

```text
起動: 台帳
起動: 投票
起動: 画面
--- 全員が起動した
終了: 画面
終了: 投票
終了: 台帳
```

起動は一覧の順、終了は逆の順です。頼っているほうを先に止めるので、終わりかけのプロセスが、いなくなった相手を探すことはありません。

</details>

### 2. 直す（10分）

[fix.exs](fix.exs)は、起動に失敗します。表示された値を、外側から内側へ読み、原因を見つけてください。

見本の出力（`answers/fix.exs`）：

```text
台帳に載った数: 1
```

- できた基準: 見本と同じ出力になり、エラーのどの部分から原因がわかったかを言える

<details>
<summary>ヒント1</summary>

`:failed_to_start_child`の次に、起動できなかった子の名前があります。

</details>

<details>
<summary>ヒント2</summary>

名前の次にある`message:`が、その子の挙げた理由です。`unknown registry`は、台帳が見つからない、という意味です。その後ろに並ぶ行は、読み飛ばして構いません。

</details>

### 3. 変える（20分）

[change.exs](change.exs)は、必要になるたびに部屋のプロセスを増やします。

1. 同じ部屋を2回開いたら、`{:error, :already_open}`を返す
2. 部屋を探し、`{:ok, pid}`か`{:error, :not_found}`を返す`find/1`を足す

見本の出力（`answers/change.exs`）：

```text
:error
{:error, :already_open}
:ok
{:error, :not_found}
```

- できた基準: 見本と同じ出力になり、「先に探して、いなければ開く」という2段階の書き方では困る理由を言える

<details>
<summary>ヒント1</summary>

直す前の2回目の戻り値を、そのまま表示してみてください。`{:error, {:already_started, pid}}`が返っています。

</details>

<details>
<summary>ヒント2</summary>

台帳から探すには、`Registry.lookup(Rooms, id)`を使います。戻り値はリストです。

</details>

### 4. 作る（25分）

300ミリ秒の間、誰からも使われなければ、自分から終わるサーバーを作ってください。`DynamicSupervisor`の下で起動し、次の2つを確かめます。

- 150ミリ秒おきに使っている間は、終わらない
- 放っておくと終わり、起動し直されない

見本の出力（`answers/idle.exs`）：

```text
使っている間: true
放っておいたあと: false
残っている子の数: 0
```

- できた基準: 見本と同じ出力になり、`restart: :transient`を消すと何が変わるかを確かめた

<details>
<summary>ヒント1</summary>

`init/1`の戻り値を`{:ok, 状態, ミリ秒}`にすると、その時間、何も届かなければ`:timeout`というメッセージが届きます。`handle_call/3`の戻り値にも、同じように時間を付けられます。

</details>

<details>
<summary>ヒント2</summary>

自分から終わるには、`{:stop, :normal, 状態}`を返します。

</details>

## 発展課題

### 1. 動いている監視ツリーを、図で見る

`sample-code/chapter12/12-05/quick_poll/`で`iex -S mix`を起動し、投票を2つ開いてから、`:observer.start()`で監視ツリーを表示してください。親と子の関係を、紙に書き写します。

- できた基準: 投票1つにつき、専用の監視役とサーバーの2つが増えることを、図のうえで指させる

<details>
<summary>ヒント1</summary>

`QuickPoll.open("lunch", "昼食", ["カレー", "寿司"])`で投票を開けます。

</details>

<details>
<summary>ヒント2</summary>

表示されないときは、Erlang/OTPが画面の部品なしで作られている可能性があります。付録Aを確かめてください。

</details>
