# <b>18章</b> <span>Ectoによるデータの保存</span><small>ORMとは違うデータベースとの付き合い方</small>

## 本章の学習目標

- スキーマとマイグレーションを定義できる
- チェンジセットで入力を検証できる
- クエリを組み立て、必要なデータだけを取り出せる
- プロセスの状態とデータベースの役割を分けて設計できる

## オブジェクトがないのに、どう対応付けるのか

HibernateやActive RecordのようなORMは、表の1行を1つのオブジェクトに対応させます。
オブジェクトの値を書き換えて保存を呼ぶと、変わった項目を見つけて、SQLを実行してくれます。関連するデータも、`poll.getVotes()`のように触れた時点で、裏側で読み込まれます。

Elixirには、書き換えられるオブジェクトがありません。
変更を覚えておくオブジェクトも、触れたときに自動でSQLを実行するオブジェクトもない。そうなると、データベースとのやり取りは、どんな形になるのでしょうか。

**Ecto**は、Elixirの標準的なデータベースのライブラリです。
データの形、変更の内容、問い合わせを、それぞれ普通の値として表します。実際にデータベースへ届くのは、決められたモジュールを呼んだときだけです。

## Ectoの4つの部品

| 部品 | 役割 | QuickPollでの例 |
|---|---|---|
| リポジトリ（Repo） | データベースとやり取りする、ただ1つの窓口 | `QuickPoll.Repo` |
| スキーマ（Schema） | 表の1行に対応する構造体 | `PollRecord` |
| チェンジセット（Changeset） | 入力の検証と、変更の内容 | `PollRecord.changeset/2` |
| クエリ（Query） | 問い合わせの内容 | `from p in PollRecord` |

ほかの3つは、値を作るだけです。`Repo`の関数を呼ばない限り、データベースには何も起こりません。
コードのなかで`Repo.`を探せば、データベースを使う場所がすべて見つかります。

## スキーマとマイグレーション

表の構造の変更は、**マイグレーション**というファイルに書きます。
変更を順番に積み重ね、どの環境でも同じ構造を作れるようにするしくみです。

<span class="listing-number">**サンプルコード18-1**　quick_poll/priv/repo/migrations/20261226000000_create_polls.exs</span>

```elixir
defmodule QuickPoll.Repo.Migrations.CreatePolls do
  use Ecto.Migration

  def change do
    create table(:polls, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :title, :string, null: false
      add :status, :string, null: false, default: "open"
      timestamps(type: :utc_datetime)
    end

    create table(:options) do
      add :label, :string, null: false
      add :position, :integer, null: false

      add :poll_id,
          references(:polls, type: :binary_id, on_delete: :delete_all),
          null: false
    end

    create unique_index(:options, [:poll_id, :label])

    create table(:votes) do
      add :voter, :string, null: false

      add :poll_id,
          references(:polls, type: :binary_id, on_delete: :delete_all),
          null: false

      add :option_id, references(:options, on_delete: :delete_all),
        null: false

      timestamps(type: :utc_datetime)
    end

    # 1人1票を、最後に守るのはデータベース
    create unique_index(:votes, [:poll_id, :voter])
  end
end
```

投票、選択肢、票の3つの表を作ります。
`mix ecto.migrate`で実行し、`mix ecto.rollback`で1つ前に戻せます。どこまで実行したかは、データベースに記録されます。

最後の`unique_index(:votes, [:poll_id, :voter])`が、この設計の要です。
同じ投票に、同じ人の票が2行入ることを、データベースが断ります。プログラムのほうに間違いがあっても、1人1票が破られることはありません。

表の1行に対応するのが、スキーマです。

<span class="listing-number">**サンプルコード18-1**　quick_poll/lib/quick_poll/store/poll_record.ex（抜粋）</span>

```elixir
  @primary_key {:id, :binary_id, autogenerate: true}
  schema "polls" do
    field :title, :string
    field :status, Ecto.Enum, values: [:open, :closed], default: :open
    # 画面では、1行に1つずつ選択肢を書いてもらう
    field :options_text, :string, virtual: true

    has_many :options, OptionRecord,
      foreign_key: :poll_id,
      preload_order: [asc: :position]

    has_many :votes, VoteRecord, foreign_key: :poll_id
    timestamps(type: :utc_datetime)
  end
```

`schema`は、列の名前と型を持つ構造体を定義します。中身は、第6章で学んだ構造体です。
`Ecto.Enum`は、データベースでは文字列、Elixirではアトムとして扱う型です。決めた値だけに変換するので、アトムが増え続ける心配はありません。
`options_text`には、`virtual: true`が付いています。画面で受け取るためだけの項目で、表には保存しません。

モジュールの名前は、`Poll`ではなく`PollRecord`にしました。
計算に使う`QuickPoll.Poll`とは別のものだと、はっきりさせるためです。理由は、章の後半で説明します。

### SQLiteとPostgreSQL

本書では、準備の要らないSQLiteを使います。データベースの中身は、1つのファイルです。
手元で学んだり、1台の機械で動かしたりするには、これで十分に役立ちます。

複数の機械で動かす場合や、同時の書き込みが多い場合は、PostgreSQLが向いています。
切り替えで変えるのは、次の3か所です。スキーマも、チェンジセットも、クエリも変えません。

1つ目は、`mix.exs`の部品です。`ecto_sqlite3`の行を、次の行に置き換えます。

```elixir
{:postgrex, ">= 0.0.0"}
```

2つ目は、`repo.ex`のアダプターです。**アダプター**は、Ectoの共通の命令を、それぞれのデータベースの言葉に訳す部品です。

```elixir
use Ecto.Repo,
  otp_app: :quick_poll,
  adapter: Ecto.Adapters.Postgres
```

3つ目は、接続先です。SQLiteではファイルの場所を書きましたが、PostgreSQLは別に動いているサーバーなので、住所と利用者を書きます。`dev.exs`なら、次のようになります。

```elixir
config :quick_poll, QuickPoll.Repo,
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  database: "quick_poll_dev",
  pool_size: 10
```

`test.exs`は`database:`の名前を変え、公開用の`runtime.exs`は環境変数から読みます。手順の全体は、演習課題に用意しました。

本書のQuickPollをPostgreSQL 14と16に切り替えたところ、テストはすべて通りました。
しかし、違いがなくなるわけではありません。試して見つかった違いを、挙げておきます。

| 比べる点 | SQLite | PostgreSQL |
|---|---|---|
| `:string`の列の長さ | 制限しない | 255文字まで。超えると例外になる |
| 文字コードの正しくない文字列 | そのまま保存する | 例外になる |
| 同時に書き込める数 | データベース全体で1つ | 別々の行なら、同時に書き込める |
| 準備するもの | ファイルの置き場所 | サーバー、利用者、パスワード |

1行目は、実際に見落としていました。
選択肢の長さを確かめていなかったので、300文字の選択肢が、SQLiteでは保存でき、PostgreSQLでは例外になったのです。
次に見る検証には、このとき加えた1つが入っています。データベースの違いに頼らず、アプリの決まりとして、先に確かめておくのが安全です。

## チェンジセットで検証する

利用者の入力は、そのまま信用できません。
項目が足りない、長すぎる、選択肢が1つしかない。さらに、画面にはない項目を、こっそり送ってくる人もいます。

**チェンジセット**は、「元のデータに、どんな変更を加えようとしているか」と「どこが間違っているか」をまとめた値です。

<span class="listing-number">**サンプルコード18-1**　quick_poll/lib/quick_poll/store/poll_record.ex（抜粋）</span>

```elixir
  # 入力から受け取ってよい項目
  @inputs [:title, :options_text]

  def changeset(poll, attrs) do
    poll
    |> cast(attrs, @inputs)
    |> validate_required(@inputs, message: "を入力してください")
    |> validate_length(:title, max: 50, message: "は50文字までです")
    |> validate_options()
  end

  defp validate_options(changeset) do
    labels = changeset |> get_field(:options_text) |> to_labels()

    cond do
      # 未入力のエラーは、すでに付いている
      labels == [] ->
        changeset

      length(labels) < 2 ->
        add_error(changeset, :options_text, "は2つ以上必要です")

      length(labels) > 10 ->
        add_error(changeset, :options_text, "は10個までです")

      Enum.any?(labels, &(String.length(&1) > 50)) ->
        add_error(changeset, :options_text, "は1つ50文字までです")

      true ->
        put_assoc(changeset, :options, to_options(labels))
    end
  end

  defp to_labels(nil), do: []
```

`cast/3`が、入力から、許可した項目だけを取り出します。
許可したのは、`@inputs`に並べた`title`と`options_text`だけです。`@inputs`のように、モジュールのうえのほうで`@名前 値`と書くと、そのモジュールのなかで使う定数になります。
`validate_`で始まる関数が、条件を1つずつ確かめ、間違いを書き加えていきます。
どの関数も、チェンジセットを受け取り、チェンジセットを返します。`conn`を流すPlugと、同じ形です。

`validate_options/1`は、自分で書いた検証です。
`cond`は、条件を上から順に確かめ、最初に真になったところを実行します。Javaの`else if`の並びにあたり、最後の`true ->`が`else`の役目です。
1行に1つずつ書かれた文字を選択肢に分け、数と長さを確かめ、`options`の表の行に変えています。

動かして確かめましょう。検証には、データベースもプロセスも要りません。

<span class="listing-number">**サンプルコード18-1**　quick_poll/examples/changeset.exs</span>

```elixir
# 検証には、データベースもプロセスも要らない
input = %{"title" => "", "options_text" => "カレー", "status" => "closed"}
changeset = QuickPoll.change(input)

IO.inspect(changeset.valid?, label: "正しいか")

for {field, {message, _}} <- Enum.reverse(changeset.errors) do
  IO.puts("#{field}#{message}")
end

changeset =
  QuickPoll.change(%{title: "昼食", options_text: "カレー\n寿司\n\nカレー"})

IO.inspect(changeset.valid?, label: "正しいか")
IO.inspect(Map.keys(changeset.changes), label: "変わる項目")

labels = Enum.map(changeset.changes.options, & &1.data.label)
IO.inspect(labels, label: "選択肢")
```

実行結果：

```
正しいか: false
titleを入力してください
options_textは2つ以上必要です
正しいか: true
変わる項目: [:options, :title, :options_text]
選択肢: ["カレー", "寿司"]
```

1つ目の入力では、2つの間違いが見つかりました。最初の間違いで止まらず、すべて集めてくれるので、画面で一度に表示できます。
入力には`"status" => "closed"`も入れてありましたが、許可していないので無視されました。
2つ目は正しい入力です。空の行と、重複した「カレー」は取り除かれています。

同じ考え方を、ほかの言語で書くと、次のようになります。

※ここではJavaで表現しますが、入力の確認と、誤りの一覧を返す形は、どの言語でもよく書かれます。

<span class="listing-number">**サンプルコード18-1**　Validation.java</span>

```java
record PollForm(String title, List<String> options) {
    // 誤りを集めて返す。空なら、保存してよい
    Map<String, String> errors() {
        var errors = new LinkedHashMap<String, String>();
        if (title.isBlank()) errors.put("title", "を入力してください");
        if (options.size() < 2) errors.put("options", "は2つ以上必要です");
        return errors;
    }
}

void main() {
    IO.println(new PollForm("", List.of("カレー")).errors());
    IO.println(new PollForm("昼食", List.of("カレー", "寿司")).errors());
}
```

実行結果：

```
{title=を入力してください, options=は2つ以上必要です}
{}
```

誤りを集めて返すところは同じです。
チェンジセットが違うのは、誤りだけでなく、変更の内容も一緒に持っていることです。
そのままデータベースに渡せば、変わった項目だけを保存でき、そのまま画面に渡せば、入力した値と誤りを並べて表示できます。画面での使い方は、第19章で見ます。

### 最後に守るのは、データベース

検証だけでは防げないこともあります。
「まだ投票していないか」を調べてから保存すると、調べてから保存するまでの間に、もう1件が割り込みます。第9章の在庫と、同じ問題です。

確実なのは、一意制約のように、データベースに断らせることです。
投票の保存では、制約に当たったときに、エラーではなく「選び直し」として扱います。

<span class="listing-number">**サンプルコード18-1**　quick_poll/lib/quick_poll/store.ex（抜粋）</span>

```elixir
  def save_vote(poll_id, voter, label) do
    option =
      Repo.one!(
        from o in OptionRecord,
          where: o.poll_id == ^poll_id and o.label == ^label
      )

    Repo.insert!(
      %VoteRecord{poll_id: poll_id, voter: voter, option_id: option.id},
      on_conflict: {:replace, [:option_id, :updated_at]},
      conflict_target: [:poll_id, :voter]
    )

    :ok
  end
```

`on_conflict:`は、同じ投票と投票者の行がすでにあれば、選択肢と更新日時だけを置き換える、という指定です。
確認と更新が1つのSQLで終わるので、間に割り込まれません。

選び直しを認めないアプリなら、`on_conflict:`を書かず、チェンジセットに`unique_constraint/3`を加えます。
制約に当たったときの失敗が、例外ではなく、`{:error, changeset}`として返ってきます。

## クエリとトランザクション

クエリは、`from`で書きます。

<span class="listing-number">**サンプルコード18-2**　quick_poll/examples/queries.exs</span>

```elixir
Code.require_file("support.exs", __DIR__)
path = Example.start("queries")

import Ecto.Query
alias QuickPoll.{Repo, Store}
alias QuickPoll.Store.{PollRecord, VoteRecord}

{:ok, %{id: id}} =
  Store.create(%{title: "昼食", options_text: "カレー\n寿司"})

for {voter, option} <- [{"花子", "寿司"}, {"太郎", "寿司"}],
    do: Store.save_vote(id, voter, option)

# 関連は、頼まなければ読み込まれない
poll = Repo.get!(PollRecord, id)
IO.inspect(Ecto.assoc_loaded?(poll.options), label: "読み込み済みか")
poll = Repo.preload(poll, :options)
IO.inspect(Enum.map(poll.options, & &1.label), label: "選択肢")

# クエリは値なので、あとから条件を足せる
votes = from v in VoteRecord, where: v.poll_id == ^id
IO.inspect(Repo.aggregate(votes, :count), label: "全員の票")
one = from v in votes, where: v.voter == ^"花子"
IO.inspect(Repo.aggregate(one, :count), label: "花子の票")

by_option =
  from v in votes,
    join: o in assoc(v, :option),
    group_by: o.label,
    select: {o.label, count(v.id)}

IO.inspect(Repo.all(by_option), label: "集計")
Example.remove(path)
```

実行結果：

```
読み込み済みか: false
選択肢: ["カレー", "寿司"]
全員の票: 2
花子の票: 1
集計: [{"寿司", 2}]
```

最初の行で読み込んだ`support.exs`は、使い捨てのデータベースを用意する補助のファイルです。
`import Ecto.Query`は、`from`を、モジュール名なしで使うための宣言です。忘れると、`from`が見つからないというエラーになります。

### 関連は、頼んだときだけ読み込む

投票を取り出しただけでは、選択肢は読み込まれていませんでした。
Ectoには、触れた時点で自動で読み込むしくみがありません。必要なものは、`Repo.preload/2`で頼みます。

不便に見えますが、これは意図して作られた制限です。
自動の読み込みは、一覧の画面で特に困ります。20件の投票を表示しながら、1件ごとに選択肢を読むと、気付かないうちに21回の問い合わせが実行されます。N+1問題と呼ばれるものです。
Ectoでは、読み込んでいないデータを使おうとするとエラーになるので、開発中に気付けます。
20件の一覧に`Repo.preload(polls, :options)`とすれば、選択肢の問い合わせは1回にまとまります。

### クエリは、組み立てられる値

`votes`というクエリは、作っただけでは実行されません。
値なので、変数に入れ、あとから条件を足して、別のクエリを作れます。`one`は、`votes`に投票者の条件を足したものです。

`^id`の`^`は、外側の変数の値を使うという印です。
値はSQLの文に直接つながれず、別に渡されます。利用者の入力を使っても、SQLインジェクションは起こりません。

集計や結合も、`from`のなかに書けます。
手元にすべての行を読み込んで`Enum`で数えるより、データベースに数えさせるほうが、多くの場合は速く、メモリも使いません。

### まとめて成功させ、まとめて失敗させる

「票をすべて消し、締め切った投票を受付中に戻す」という処理を考えます。
途中で止まって、票だけが消えた状態になっては困ります。

<span class="listing-number">**サンプルコード18-2**　quick_poll/examples/transaction.exs</span>

```elixir
Code.require_file("support.exs", __DIR__)
path = Example.start("transaction")

import Ecto.Query
alias Ecto.Multi
alias QuickPoll.{Repo, Store}
alias QuickPoll.Store.{PollRecord, VoteRecord}

{:ok, %{id: id}} =
  Store.create(%{title: "昼食", options_text: "カレー\n寿司"})

:ok = Store.save_vote(id, "花子", "寿司")
poll = from p in PollRecord, where: p.id == ^id
votes = from v in VoteRecord, where: v.poll_id == ^id

# 票を消してから、締め切り済みなら受付中に戻す
reset =
  Multi.new()
  |> Multi.delete_all(:votes, votes)
  |> Multi.run(:check, fn repo, _done ->
    if repo.one!(poll).status == :closed,
      do: {:ok, :closed},
      else: {:error, :still_open}
  end)
  |> Multi.update_all(:poll, poll, set: [status: :open])

{:error, step, reason, _done} = Repo.transact(reset)
IO.inspect({step, reason}, label: "止まった手順")
IO.inspect(Repo.aggregate(votes, :count), label: "残っている票")

:ok = Store.save_closed(id)
{:ok, %{votes: {deleted, _}}} = Repo.transact(reset)
IO.inspect(deleted, label: "消した票")
Example.remove(path)
```

実行結果：

```
止まった手順: {:check, :still_open}
残っている票: 1
消した票: 1
```

`Ecto.Multi`は、行いたいことに名前を付けて、順に並べた値です。
`Repo.transact/1`に渡すと、1つのトランザクションのなかで、上から実行されます。

まだ締め切っていない投票では、`:check`の手順が`{:error, :still_open}`を返しました。
その前の`:votes`の手順で消した票も元に戻り、1件残っています。どの手順で、なぜ止まったのかも、戻り値からわかります。
締め切ったあとは、すべての手順が成功しました。

手順の並びも、ただの値です。関数に分けて組み立て、条件によって手順を足すこともできます。

## プロセスの状態とデータベースの分担

第11章から、答えを先延ばしにしていた問題があります。
投票サーバーが落ちて立て直されると、票が消えてしまう、という問題です。

データベースがあれば、票はもう消えません。
では、投票サーバーのプロセスは、もう要らないのでしょうか。毎回データベースから数え直しても、アプリは作れます。
QuickPollでは、次のように役割を分けました。

| | データベース | 投票サーバー |
|---|---|---|
| 持つもの | 票の正しい記録 | 計算のための写し |
| 失ったら | 困る | 読み直せばよい |
| 受け持つこと | 消えないこと、1人1票の制約 | 依頼を1列に並べること、結果をすぐ返すこと、変わったと知らせること |

正しいのは、いつもデータベースのほうです。
プロセスが持つのは写しなので、いつ失っても構いません。第11章の表の「作り直せる状態」になりました。

サーバーは、起動するときに、データベースから投票を組み立てます。

<span class="listing-number">**サンプルコード18-3**　quick_poll/lib/quick_poll/poll_server.ex（抜粋）</span>

```elixir
  def init(opts) do
    id = Keyword.fetch!(opts, :id)
    idle = Keyword.get(opts, :idle_ms, @idle_ms)

    # 調べるときに、どの投票のプロセスかがわかるようにする
    Process.set_label({:poll, id})

    case Store.load(id) do
      {:ok, poll} -> {:ok, %{id: id, poll: poll, idle: idle}, idle}
      # 無い投票は異常ではないので、エラーにせず起動をやめる
      {:error, :not_found} -> :ignore
    end
  end
```

落ちて立て直されたときも、同じ`init/1`が動きます。復旧のための特別なコードは、書いていません。
`:ignore`は、「起動をやめるが、異常ではない」という戻り値です。存在しない投票のURLを開かれたときに使います。

`{:ok, 状態, idle}`の3番目は、待つ時間の上限です。
5分間、何の依頼も来なければ`:timeout`というメッセージが届き、サーバーは正常に終わります。必要になれば、また読み直して起動します。見る人のいない投票のために、プロセスを残しておく必要はありません。

第12章で、`init/1`では時間のかかることをしない、と説明しました。
ここでデータベースを読んでいるのは、投票1件の読み込みがすぐに終わり、中身がなければ依頼に答えられないからです。起動を待つのも、その投票を開いた人だけです。

票を受け付ける処理は、次の順番です。

<span class="listing-number">**サンプルコード18-3**　quick_poll/lib/quick_poll/poll_server.ex（抜粋）</span>

```elixir
  def handle_call({:vote, voter, option}, _from, state) do
    case Poll.vote(state.poll, voter, option) do
      {:ok, poll} ->
        # 保存してから、写しを更新し、知らせる
        :ok = Store.save_vote(state.id, voter, option)
        {:reply, :ok, publish(state, poll), state.idle}

      {:error, reason} ->
        {:reply, {:error, reason}, state, state.idle}
    end
  end
```

`Poll.vote/3`で決まりを確かめ、データベースに保存し、写しを更新して、最後に返事をします。
保存に失敗すれば、`:ok = ...`の行で落ちます。写しは更新されず、投票した人にも`:ok`は届きません。立て直されたサーバーは、保存されているところから始まります。
「受け付けました」と返事をした票は、必ずデータベースにあります。

### 表の行と、計算の値を分ける

`Store.load/1`の最後で、`PollRecord`を`QuickPoll.Poll`に変換しています。

<span class="listing-number">**サンプルコード18-3**　quick_poll/lib/quick_poll/store.ex（抜粋）</span>

```elixir
  defp to_poll(record) do
    %Poll{
      title: record.title,
      status: record.status,
      options: Enum.map(record.options, & &1.label),
      votes: Map.new(record.votes, &{&1.voter, &1.option.label})
    }
  end
```

2つの構造体は似ていますが、形が違います。
データベースでは、票は1行ずつ別の表に入っています。計算では、投票者から選択肢へのマップのほうが便利です。

わざわざ分けたことで、第7章で作った`Poll`は、データベースのことを何も知らないままです。
表の構造を変えても、変換する関数を直すだけで済みます。計算のテストは、これまでどおり、一瞬で終わります。

小さなアプリでは、スキーマの構造体を、そのまま画面や計算で使うことも多くあります。
分ける手間に見合うのは、表の形と、計算に都合のよい形が違ってきたときです。

## QuickPollを育てる

投票のプロセスを落としても票が残ることを、テストで確かめています。

<span class="listing-number">**サンプルコード18-3**　quick_poll/test/quick_poll_test.exs（抜粋）</span>

```elixir
  test "投票のプロセスが落ちても、票は残る", %{id: id} do
    :ok = QuickPoll.vote(id, "花子", "寿司")
    {:ok, old} = QuickPoll.ensure_started(id)
    ref = Process.monitor(old)
    Process.exit(old, :kill)
    assert_receive {:DOWN, ^ref, _, _, _}

    # 監視役が立て直す前でも後でも、同じ結果になる
    assert {:ok, poll} = QuickPoll.get(id)
    assert poll.votes == %{"花子" => "寿司"}
    assert {:ok, new} = QuickPoll.ensure_started(id)
    assert new != old
  end
```

第14章の同じテストでは、立て直されたあとの票は空でした。いまは、花子の票が残っています。

手元でも確かめられます。
`iex -S mix phx.server`で起動し、画面で投票したあと、IExで次のように打ってください。`id`には、URLにある投票のidを入れます。

```elixir
{:ok, pid} = QuickPoll.ensure_started(id)
Process.exit(pid, :kill)
QuickPoll.get(id)
```

票は、消えていないはずです。画面のほうも、何事もなかったように投票を続けられます。
IExを終了し、起動し直しても、結果は変わりません。

### データベースを使うテスト

データベースを使うテストでは、テストごとの変更が、終わったあとに取り消されます。
`Ecto.Adapters.SQL.Sandbox`というしくみが、テスト全体をトランザクションで包んでいるからです。前のテストのデータが、次のテストに混ざることはありません。

投票サーバーのような別のプロセスも、同じ接続を使う必要があります。
そのため、QuickPollでは`async: false`にして、テストを1つずつ動かし、終わる前に投票サーバーも止めています。

## 本章のまとめ

本章では、データベースとのやり取りを、値の変換として書く方法を学びました。

- データベースに届くのは、`Repo`の関数を呼んだときだけである
- チェンジセットは、許可した項目の変更と、誤りの一覧を持つ値である
- 関連は自動では読み込まれない。必要なものを`preload`で頼む
- 1人1票のような決まりは、最後にデータベースの制約で守る
- 票の正しい記録はデータベースに置き、プロセスは、失っても作り直せる写しを持つ

## 章末演習

本章の演習課題は、GitHubリポジトリに用意しています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/exercises/chapter18/`</span>。
実際に手を動かしてコードを確認しながら理解を深めてください。

### 次のステップ

JavaScriptをほとんど書かずに、投票の結果をリアルタイムに画面へ届けます。
基礎課題が完了したら、次の章に進みましょう。
