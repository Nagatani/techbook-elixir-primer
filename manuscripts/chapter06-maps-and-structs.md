# <b>6章</b> <span>マップと構造体によるモデル化</span><small>クラスを使わないデータ設計</small>

## 本章の学習目標

- マップ・キーワードリスト・構造体を使い分けられる
- データとそれを扱う関数をモジュールにまとめられる
- ネストしたデータを安全に更新できる

## クラスがないと、データをどう設計するのか

クラスは、データの形、データを変える処理、外から触らせない範囲を、まとめて決めるしくみです。
Elixirでは、それぞれを別の道具で表します。

| クラスの役割 | Elixirの道具 |
|---|---|
| データの形を決める | 構造体 |
| データを変える処理を置く | モジュールの関数 |
| 外から触らせない | 公開関数と、守るべき約束 |
| 変わり続ける状態を持つ | プロセス（第9章から） |

最後の行に注目してください。オブジェクトには、データを表す役割と、状態を持ち続ける役割があります。
Elixirでは、この2つがはっきり分かれます。本章で扱うのは、データのほうだけです。

分けると、何がうれしいのでしょうか。
投票の決まりを確かめたいだけなら、データと関数だけで済みます。同時に来た依頼の順番や、落ちたときのことは考えなくて構いません。
状態を持ち続ける話は、必要になったときに、別の道具で加えます。

## マップとキーワードリスト

マップは、キーと値の組を集めたものです。読み方によって、キーがないときの動きが変わります。

<span class="listing-number">**サンプルコード6-1**　maps.exs</span>

```elixir
poll = %{title: "昼食", status: :open}

# 必ずあるキーは、点で読む。なければ、その場で止まる
IO.puts(poll.title)

# 角かっこで読むと、キーがなくても nil になる
IO.inspect(poll[:titel], label: "打ち間違い")
IO.inspect(Map.fetch(poll, :titel), label: "Map.fetch")
IO.inspect(Map.get(poll, :limit, 100), label: "既定の値")

# | を使う更新は、すでにあるキーだけに使える
IO.inspect(%{poll | status: :closed})
IO.inspect(Map.put(poll, :limit, 50))

# 文字列のキーとアトムのキーは、別のもの
IO.inspect(%{"title" => "夕食"}[:title], label: "種類の違うキー")
```

実行結果：

```
昼食
打ち間違い: nil
Map.fetch: :error
既定の値: 100
%{status: :closed, title: "昼食"}
%{status: :open, title: "昼食", limit: 50}
種類の違うキー: nil
```

`poll[:titel]`は、打ち間違いなのに`nil`を返しました。その`nil`は、離れた場所で別のエラーを起こします。
`poll.titel`なら、その場で`KeyError`になります。次のように使い分けましょう。

- 必ずあるはずのキーは、`poll.title`で読む
- ないことが普通にあるキーは、`Map.fetch/2`か`Map.get/3`で読む

更新にも、同じ考え方があります。
`%{poll | status: :closed}`は、すでにあるキーだけを変えられます。キーを打ち間違えれば`KeyError`です。新しいキーを足すときは、`Map.put/3`を使います。

最後の行のように、`"title"`と`:title`は別のキーです。
アトムのキーは`title: 値`と短く書けます。それ以外のキーは、`"title" => 値`のように`=>`を使います。
マップには、アトムだけでなく、文字列や数、タプルまで、どんな値でもキーにできます。
外から届いたJSONやフォームの値は、文字列のキーを持ちます。第3章で触れたとおり、アトムは消えないので、外から来たキーをアトムに変換してはいけません。

表示されるキーの順番には、意味がありません。順番が必要なら、リストで持ちます。

### 省略できる指定は、キーワードリストで受け取る

関数の細かい指定には、キーワードリストを使います。

<span class="listing-number">**サンプルコード6-2**　keywords.exs</span>

```elixir
defmodule Report do
  # 省略できる指定は、最後の引数でまとめて受け取る
  def show(title, opts \\ []) do
    mark = Keyword.get(opts, :mark, "■")
    IO.puts("#{mark} #{title}")
  end
end

Report.show("昼食")
Report.show("昼食", mark: "●")

# 正体は、{アトム, 値} のリスト
IO.inspect([mark: "●"] == [{:mark, "●"}])
```

実行結果：

```
■ 昼食
● 昼食
true
```

`opts \\ []`は、省略したときの値を決める書き方です。
呼び出し側では、最後の引数の角かっこを省略できるので、名前付き引数のように見えます。
正体はリストなので、同じキーを2回書けて、順番も保たれます。データの保存にはマップ、関数の指定にはキーワードリスト、と考えれば迷いません。

クラスやオブジェクトとの対応は、付録B「他言語との対応表」にもまとめています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/appendix/language-comparison/`</span>。

## 構造体で形を決める

マップには、どんなキーでも入ります。
投票には題名と選択肢が必ずある、という約束を表すには、**構造体**を使います。

<span class="listing-number">**サンプルコード6-3**　struct.exs</span>

```elixir
defmodule Poll do
  @enforce_keys [:title, :options]
  defstruct [:title, :options, status: :open, votes: %{}]
end

defmodule Demo do
  def run do
    poll = %Poll{title: "昼食", options: ["カレー", "寿司"]}
    IO.inspect(poll)
    IO.puts("構造体か: #{is_struct(poll, Poll)}")

    # 正体は、型の名前を持ったマップ
    IO.inspect(poll.__struct__, label: "__struct__")

    # 元の値は変わらない
    closed = %{poll | status: :closed}
    IO.puts("#{poll.status} → #{closed.status}")
  end
end

Demo.run()
```

実行結果：

```
%Poll{
  title: "昼食",
  options: ["カレー", "寿司"],
  status: :open,
  votes: %{}
}
構造体か: true
__struct__: Poll
open → closed
```

`defstruct`で項目と初期値を決め、`@enforce_keys`で省略できない項目を指定します。
`%Poll{title: "昼食"}`のように選択肢を忘れると、コンパイルエラーになります。項目名の打ち間違いも同じです。

構造体の正体は、`__struct__`というキーに型の名前を持つマップです。振る舞いは持ちません。
Javaのレコードに近い存在ですが、メソッドは書けず、項目の値を確かめるコンストラクターもありません。

更新には、マップと同じ`%{poll | ...}`を使います。元の`poll`は変わりません。

変わるのは一部だけなのに、毎回すべてをコピーするのは無駄だと感じるでしょうか。
実際には、変わらない項目の中身は、新しい構造体と元の構造体で共有されます。値が書き換わらないので、共有しても困りません。
選択肢が何百あっても、`status`を変えるだけなら、選択肢のリストはコピーされません。

### 日付は、日付として比べる

構造体を`<`や`Enum.max/1`で比べると、思わぬ結果になることがあります。

<span class="listing-number">**サンプルコード6-4**　dates.exs</span>

```elixir
dates = [~D[2026-02-01], ~D[2026-01-31]]

IO.inspect(Enum.max(dates), label: "構造としての比較")
IO.inspect(Enum.max(dates, Date), label: "日付としての比較")
IO.inspect(Date.compare(~D[2026-02-01], ~D[2026-01-31]))
```

実行結果：

```
構造としての比較: ~D[2026-01-31]
日付としての比較: ~D[2026-02-01]
:gt
```

`~D[2026-02-01]`は、日付の値を直接書くための記法です。`~`と1文字で始まる書き方を、まとめて**シギル**と呼びます。

1つ目は、2月1日より1月31日が大きいと答えました。
`<`や`>`は、マップとしての中身を決まった順に比べるだけで、日付の意味を知りません。
`Enum.max/2`や`Enum.sort/2`に`Date`を渡すか、`Date.compare/2`を使ってください。
日付のほか、時刻や、精度の高い小数を表す`Decimal`でも同じです。

## データと関数をモジュールにまとめる

構造体を定義したモジュールには、その構造体を扱う関数も置きます。
関数の形は、2つにそろえます。

- `new/2`のように、新しい構造体を作って返す
- `vote/3`のように、構造体を第1引数で受け取り、新しい構造体を返す

この形なら、パイプ演算子でつながります。
利用する側に`poll.votes`の中身を直接変えさせず、`Poll.vote/3`を通してもらうのが、Elixirでのカプセル化です。

プロジェクトで使うときの手がかりは、関数の置き場所です。
投票に関することは、`Poll`モジュールを開けばわかる、という状態を保ちます。

ただし、言語が強制するわけではありません。Javaの`private`フィールドと違って、構造体の中身は外から読めますし、作ることもできます。
守られるのは、値がほかの場所から書き換えられないことです。
内部の持ち方を変えたくなったときに困らないように、中身に触れるのは定義したモジュールだけ、と約束しておきます。

## ネストしたデータを更新する

マップのなかのマップを更新するときは、内側から順に新しい値を作ります。

<span class="listing-number">**サンプルコード6-5**　nested.exs</span>

```elixir
poll = %{title: "昼食", counts: %{"寿司" => 2}, owner: %{name: "花子"}}

# 1段ずつ更新する
counts = Map.update(poll.counts, "寿司", 1, &(&1 + 1))
IO.inspect(%{poll | counts: counts}.counts)

# キーがなければ、3つ目の引数の値から始まる
IO.inspect(Map.update(poll.counts, "カレー", 1, &(&1 + 1)))

# 道順を書いて、奥の値だけを変える
renamed = update_in(poll.owner.name, &(&1 <> "さん"))
IO.puts(renamed.owner.name)
```

実行結果：

```
%{"寿司" => 3}
%{"カレー" => 1, "寿司" => 2}
花子さん
```

`Map.update/4`は、キーがあれば関数で変換し、なければ初期値を入れます。
初期値には、関数が適用されません。1票目の`1`が、そのまま入ります。

`update_in/2`は、道順を書くだけで、途中の入れ物も作り直してくれます。

`poll.owner.address.city`のように何段も続くときは、更新の書き方より先に、データの形を見直しましょう。
何度も探すものは、IDをキーにしたマップで持つと、浅く保てます。

## QuickPollを育てる

`QuickPoll.Poll`の原型になる構造体と、作成、投票、集計の関数をまとめます。

<span class="listing-number">**サンプルコード6-6**　poll.exs</span>

```elixir
defmodule Poll do
  @enforce_keys [:title, :options]
  defstruct [:title, :options, status: :open, votes: %{}]

  def new(title, options), do: %Poll{title: title, options: options}

  # 投票者をキーにするので、もう一度投票すると選び直しになる
  def vote(%Poll{} = poll, voter, option) do
    %{poll | votes: Map.put(poll.votes, voter, option)}
  end

  def close(%Poll{} = poll), do: %{poll | status: :closed}

  # 0票の選択肢も含めて、票の多い順に並べる
  def results(%Poll{} = poll) do
    counts = poll.votes |> Map.values() |> Enum.frequencies()

    poll.options
    |> Enum.map(&{&1, Map.get(counts, &1, 0)})
    |> Enum.sort_by(&elem(&1, 1), :desc)
  end
end

poll =
  Poll.new("昼食", ["カレー", "寿司"])
  |> Poll.vote("花子", "カレー")
  |> Poll.vote("太郎", "寿司")
  |> Poll.vote("花子", "寿司")

IO.inspect(Poll.results(poll))
IO.inspect(Poll.close(poll).status)
```

実行結果：

```
[{"寿司", 2}, {"カレー", 0}]
:closed
```

同じものを、クラスでも書いてみます。

※ここではJavaで表現しますが、クラスのある言語なら、考え方は同じです。集計は、数えるだけに短くしました。

<span class="listing-number">**サンプルコード6-6**　PollObject.java</span>

```java
class Poll {
    private final String title;
    private final List<String> options;
    private final Map<String, String> votes = new HashMap<>();
    private boolean closed = false;

    Poll(String title, List<String> options) {
        this.title = title;
        this.options = options;
    }

    void vote(String voter, String option) { votes.put(voter, option); }

    void close() { closed = true; }

    int count(String option) {
        return Collections.frequency(votes.values(), option);
    }
}

void main() {
    var poll = new Poll("昼食", List.of("カレー", "寿司"));
    poll.vote("花子", "カレー");
    poll.vote("太郎", "寿司");
    poll.vote("花子", "寿司");
    IO.println("寿司: " + poll.count("寿司") + "票");
}
```

実行結果：

```
寿司: 2票
```

データの項目も、「1人1票」の守り方も同じです。違いは、`vote`を呼んだあとにあります。

| 比べる点 | Javaのクラス | Elixirの構造体 |
|---|---|---|
| `vote`の結果 | `poll`の中身が変わる | 新しい`poll`が返る |
| 投票する前の状態 | 残らない | 元の値として残る |
| 中身を守る方法 | `private` | 書き換えられない値と、関数を通す約束 |
| 同時に呼ばれたとき | 票が失われないように、守る工夫が要る | 値は壊れない。最新の値を誰が持つかは、別に決める |

Elixirのコードでは、`Poll.vote(...)`の戻り値を受け取り忘れると、票はどこにも残りません。
クラスに慣れていると、最初のうちはよく起こす間違いです。パイプでつなぐか、`poll = Poll.vote(...)`のように受け取ってください。

最後の行の「最新の値を誰が持つか」は、第9章からの主題です。

第5章では、票を`{投票者, 選択肢}`のリストで持っていました。
ここでは、投票者をキーにしたマップに変えています。花子はカレーから寿司に選び直し、票は1つのままです。
「1人1票」という決まりを、確認の処理ではなく、データの形で守りました。

`results/1`の書き方は、ほとんど変わっていません。
関数を通して使っていれば、内部の持ち方を変えても、呼び出す側は直さずに済みます。

残っている問題もあります。`Poll.vote(poll, "次郎", "ピザ")`と書くと、選択肢にない票が入ってしまいます。
終了した投票にも、まだ投票できます。

## つまずきやすいところ

構造体はマップの一種ですが、同じように扱おうとすると、うまくいかない場面があります。

<span class="listing-number">**サンプルコード6-7**　struct_mistakes.exs</span>

```elixir
defmodule Poll do
  defstruct [:title, status: :open]
end

defmodule Demo do
  def run(poll) do
    # Map.put は、構造体にないキーでも足してしまう
    broken = Map.put(poll, :titel, "夕食")
    IO.inspect(Map.has_key?(broken, :titel), label: "余計なキー")
    IO.inspect(broken.title, label: "本来の題名")

    # | を使う更新なら、打ち間違いに気づける
    try do
      %{poll | titel: "夕食"}
    rescue
      e in KeyError -> IO.inspect(e.key, label: "ないキー")
    end

    # 角かっこは、構造体には使えない
    try do
      poll[:title]
    rescue
      e in UndefinedFunctionError ->
        IO.puts("呼ぼうとした関数: #{e.function}/#{e.arity}")
    end
  end
end

Demo.run(struct(Poll, title: "昼食"))
```

実行結果：

```
余計なキー: true
本来の題名: "昼食"
ないキー: :titel
呼ぼうとした関数: fetch/2
```

1つ目は、エラーにならないので、特に気を付けたい例です。
`Map.put/3`は、相手が構造体でも、知らないキーを足してしまいます。題名を変えたつもりが、`:titel`という余計なキーが増えただけで、本来の題名は変わっていません。

2つ目のように`%{poll | titel: ...}`と書けば、その場で`KeyError`になります。
構造体の更新には`|`を使う、と決めておけば、この間違いは防げます。

3つ目の`poll[:title]`は、マップなら動く書き方です。
構造体に使うと、`fetch/2`という、書いた覚えのない関数がないと言われます。
角かっこは、内側でその型の`fetch/2`を呼んでいますが、構造体には、はじめは用意されていません。

このエラーに出会ったら、`fetch/2`を自分で作るのではなく、`poll.title`に書き換えてください。構造体のキーは必ずあるので、点で読むほうが適しています。

## 本章のまとめ

本章では、マップと構造体でデータの形を決め、関数で変換する設計を学びました。

- 必ずあるキーは点で読み、間違いにその場で気づく
- 構造体は、項目の決まったデータであり、振る舞いも状態の変化も持たない
- 構造体を受け取り、新しい構造体を返す関数でモデルを作る
- 日付や時刻は、専用の比較を使う

## 章末演習

本章の演習課題は、GitHubリポジトリに用意しています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/exercises/chapter06/`</span>。
実際に手を動かしてコードを確認しながら理解を深めてください。

### 次のステップ

投票先が存在しないときのような、うまくいかない場合の扱い方を学びます。
基礎課題が完了したら、次の章に進みましょう。
