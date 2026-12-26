# 第18章 Ectoによるデータの保存 - 演習課題

完成形のプロジェクト`sample-code/quick_poll/`を元に取り組みます。元のコードを残せるよう、フォルダーごと写してから始めてください。

## 基礎課題

1. 投票に締め切り日時の列を追加し、過去の日時を拒む検証を書く
2. 得票数の多い順に選択肢を並べるクエリを書く

## 発展課題

1. 選び直しを認めない投票を作れるようにし、二重投票を一意制約と`unique_constraint/3`で断る
2. 写したプロジェクトを、PostgreSQLに切り替える。手順は次のとおり
   1. サーバーを用意する。Dockerなら、次のコマンドで使い捨てのものが起動する

      ```bash
      docker run --rm -e POSTGRES_PASSWORD=postgres -p 127.0.0.1:5432:5432 postgres:16
      ```

      5432番がすでに使われていれば、`127.0.0.1:5433:5432`のように左側の番号を変え、設定にも`port: 5433`を加える
   2. `mix.exs`の`{:ecto_sqlite3, ...}`を`{:postgrex, ">= 0.0.0"}`に、`lib/quick_poll/repo.ex`の`adapter:`を`Ecto.Adapters.Postgres`に変え、`mix deps.get`を実行する
   3. `config/dev.exs`と`config/test.exs`の`database:`の行を、`username: "postgres"`、`password: "postgres"`、`hostname: "localhost"`、`database: "quick_poll_dev"`（テストは`"quick_poll_test"`）に置き換える
   4. `mix test`と`mix ecto.setup`を実行し、`mix phx.server`で画面から投票する

   できた基準: テストがすべて通り、投票したあとにサーバーを再起動しても票が残っている。
   余裕があれば、選択肢の長さの検証を消し、300文字の選択肢を保存しようとすると何が起こるかを、2つのデータベースで比べる
