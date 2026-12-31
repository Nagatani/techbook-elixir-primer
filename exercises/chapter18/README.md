# 第18章 Ectoによるデータの保存 - 演習課題

完成形のプロジェクトを写し、この章の演習で使うファイルを重ねてから始めます。リポジトリの一番上のフォルダーで、次のように実行してください。

```bash
cp -R sample-code/quick_poll ~/quick_poll_18
cp -R exercises/chapter18/quick_poll/ ~/quick_poll_18/
cd ~/quick_poll_18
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

`iex -S mix`で、`QuickPoll.change/1`に次の3つを渡します。`valid?`が`true`になるものはどれでしょうか。

1. `%{"title" => "昼食", "options_text" => "カレー\n寿司", "status" => "closed"}`
2. `%{"title" => "", "options_text" => "カレー\nカレー"}`
3. `%{"title" => "昼食", "options_text" => "カレー\n\n寿司 "}`

1については、`changes`に`:status`が入るかどうかも予想してください。

- できた基準: 2のエラーが2つあることと、1の`status`が無視される理由を言える

<details>
<summary>ヒント1</summary>

`cast/3`は、許した項目だけを受け取ります。

</details>

<details>
<summary>ヒント2</summary>

選択肢は、空行と重複を除いてから数えます。

</details>

<details>
<summary>答えと説明</summary>

- 1は正しい。ただし、`status`は許した項目にないので、`changes`に入らない
- 2は正しくない。題名がなく、重複を除くと選択肢も1つしかない
- 3は正しい。空行と余分な空白は取り除かれる

</details>

### 2. 直す（10分）

`examples/fix_query.exs`は、花子の票だけを数えるつもりのコードですが、コンパイルできません。1か所だけ直してください。

```bash
MIX_ENV=test mix run --no-start examples/fix_query.exs
```

見本の出力（`examples/fix_query.exs`）：

```text
花子の票: 1
```

- できた基準: 見本と同じ出力になり、第3章の`^`との共通点を言える

<details>
<summary>ヒント1</summary>

エラーの最後の文に、直し方が書いてあります。クエリのなかの名前は、そのままではElixirの変数を指しません。

</details>

### 3. 変える（25分）

`QuickPoll.Store`に、`ranking/1`を足してください。投票のIDを受け取り、`[{"寿司", 2}, {"そば", 1}, {"カレー", 0}]`のように、選択肢と票の数を多い順に返します。0票の選択肢も含めます。同じ票数なら、書いた順にします。

- できた基準: `--only task3`のテストが通る。`left_join`を`join`に変えると、何が消えるかを確かめた

<details>
<summary>ヒント1</summary>

選択肢の表から始めます。票の表から始めると、0票の選択肢が出てきません。

</details>

<details>
<summary>ヒント2</summary>

票がなくても行を残すには、`left_join:`を使います。

</details>

<details>
<summary>ヒント3</summary>

`group_by: o.id`でまとめ、`count(v.id)`で数えます。`count`は、値のない行を数えません。

</details>

### 4. 作る（40分）

投票に、締め切りの日時`closes_at`を加えてください。

- 決めなくてもよい
- 過去の日時は、「は未来の日時にしてください」というエラーにする

できたかどうかは、次の基準で確かめます。

- できた基準: `--only task4`のテストが3件とも通る。もとからあるテストも、すべて通る

<details>
<summary>ヒント1</summary>

`mix ecto.gen.migration add_closes_at_to_polls`で、マイグレーションのひな形を作れます。

</details>

<details>
<summary>ヒント2</summary>

スキーマに`field :closes_at, :utc_datetime`を足し、`cast/3`で受け取る項目にも加えます。`validate_required/3`には加えません。

</details>

<details>
<summary>ヒント3</summary>

検証には`validate_change/3`を使います。値が変わるときだけ、渡した関数が呼ばれます。

</details>

## 発展課題

### 1. 選び直しを認めない投票

選び直しを認めない投票を作れるようにし、二重投票を一意制約と`unique_constraint/3`で断ってください。

- できた基準: 同じ人の2票目が`{:error, チェンジセット}`になり、例外では落ちない

### 2. PostgreSQLに切り替える

写したプロジェクトを、PostgreSQLに切り替えてください。手順は次のとおりです。

1. サーバーを用意する。Dockerなら、次のコマンドで使い捨てのものが起動する

   ```bash
   docker run --rm -e POSTGRES_PASSWORD=postgres -p 127.0.0.1:5432:5432 postgres:16
   ```

   5432番がすでに使われていれば、`127.0.0.1:5433:5432`のように左側の番号を変え、設定にも`port: 5433`を加える
2. `mix.exs`の`{:ecto_sqlite3, ...}`を`{:postgrex, ">= 0.0.0"}`に、`lib/quick_poll/repo.ex`の`adapter:`を`Ecto.Adapters.Postgres`に変え、`mix deps.get`を実行する
3. `config/dev.exs`と`config/test.exs`の`database:`の行を、`username: "postgres"`、`password: "postgres"`、`hostname: "localhost"`、`database: "quick_poll_dev"`（テストは`"quick_poll_test"`）に置き換える
4. `mix test`と`mix ecto.setup`を実行し、`mix phx.server`で画面から投票する

余裕があれば、選択肢の長さの検証を消し、300文字の選択肢を保存しようとすると何が起こるかを、2つのデータベースで比べてください。

- できた基準: もとからあるテストがすべて通り、投票したあとにサーバーを再起動しても票が残っている
