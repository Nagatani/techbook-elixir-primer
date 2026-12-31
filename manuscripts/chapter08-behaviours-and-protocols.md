# <b>8章</b> <span>ビヘイビアとプロトコル</span><small>継承のないポリモーフィズム</small>

## 本章の学習目標

- ビヘイビアでモジュールが守る約束を定義できる
- プロトコルでデータ型ごとの処理を追加できる
- 関数・ビヘイビア・プロトコルを目的に応じて選べる

## インターフェイスがないと、どう差し替えるのか

保存先をファイルからデータベースに変える。結果の表示形式を増やす。
オブジェクト指向では、インターフェイスを決め、実装するクラスを差し替えるところです。

Elixirでは、何によって処理を選ぶのかで、道具を使い分けます。

| 選ぶ基準 | 道具 |
|---|---|
| 差し替える処理が1つだけ | 関数を渡す |
| ひとまとまりの処理を、設定や場面で選ぶ | ビヘイビア |
| 渡されたデータの型で選ぶ | プロトコル |

簡単なものから順に見ていきます。

インターフェイスや継承との対応は、付録B「他言語との対応表」にもまとめています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/appendix/language-comparison/`</span>。

## 関数を渡せば足りる場合

結果の1行をどう書くかだけを、差し替えたいとします。

<span class="listing-number">**サンプルコード8-1**　function.exs</span>

```elixir
defmodule Report do
  # 1行の書き方だけを、呼び出す側に任せる
  def render(results, format_line) do
    results |> Enum.map(format_line) |> Enum.join("\n")
  end
end

results = [{"寿司", 3}, {"カレー", 1}]

IO.puts(Report.render(results, fn {o, n} -> "#{o}: #{n}票" end))

bar = fn {o, n} -> "#{o} #{String.duplicate("*", n)}" end
IO.puts(Report.render(results, bar))
```

実行結果：

```
寿司: 3票
カレー: 1票
寿司 ***
カレー *
```

第4章で見たとおり、関数は値です。
新しい書き方が必要になったら、呼び出す場所で関数を書くだけです。インターフェイスも、登録の手続きも要りません。
しくみを増やす前に、これで足りないかを考えましょう。

足りなくなるのは、いつも一緒に差し替える関数が2つ以上あるときです。
保存と読み込みのように組になる処理を、別々の引数で渡すと、組み合わせを間違えます。

## ビヘイビアでモジュールの約束を決める

**ビヘイビア**は、モジュールが持つべき関数の一覧です。
`@callback`で名前、引数、戻り値を決め、実装するモジュールは`@behaviour`で宣言します。
`::`の右側は、値の種類の説明です。`id :: String.t()`は「`id`は文字列」、`term()`は「どんな値でもよい」と読みます。くわしくは第15章で扱います。

<span class="listing-number">**サンプルコード8-2**　behaviour.exs</span>

```elixir
defmodule Store do
  @callback save(id :: String.t(), value :: term()) :: :ok
  @callback load(id :: String.t()) :: {:ok, term()} | :error
end

defmodule FileStore do
  @behaviour Store

  @impl true
  def save(id, value) do
    File.write!(path(id), :erlang.term_to_binary(value))
  end

  @impl true
  def load(id) do
    case File.read(path(id)) do
      {:ok, binary} -> {:ok, :erlang.binary_to_term(binary)}
      {:error, :enoent} -> :error
    end
  end

  defp path(id), do: Path.join(System.tmp_dir!(), "poll_#{id}")
end

defmodule NullStore do
  @behaviour Store

  # 何も残さない。保存の要らないテストで使う
  @impl true
  def save(_id, _value), do: :ok

  @impl true
  def load(_id), do: :error
end

# モジュール名は値なので、変数に入れて呼び出せる
for store <- [FileStore, NullStore] do
  :ok = store.save("lunch", {"寿司", 3})
  IO.inspect(store.load("lunch"), label: inspect(store))
end
```

実行結果：

```
FileStore: {:ok, {"寿司", 3}}
NullStore: :error
```

インターフェイスで書いた場合と比べてみましょう。

※ここではJavaで表現しますが、C#などのインターフェイスでも同じです。短くするため、ファイルではなくメモリに保存しています。

<span class="listing-number">**サンプルコード8-2**　Stores.java</span>

```java
interface Store {
    void save(String id, String value);
    Optional<String> load(String id);
}

class MemoryStore implements Store {
    private final Map<String, String> data = new HashMap<>();

    public void save(String id, String value) { data.put(id, value); }

    public Optional<String> load(String id) {
        return Optional.ofNullable(data.get(id));
    }
}

class NullStore implements Store {
    public void save(String id, String value) {}

    public Optional<String> load(String id) { return Optional.empty(); }
}

void main() {
    for (Store store : List.of(new MemoryStore(), new NullStore())) {
        store.save("lunch", "寿司");
        IO.println(store.load("lunch"));
    }
}
```

実行結果：

```
Optional[寿司]
Optional.empty
```

約束を決め、実装を2つ作り、使う側は約束だけを知っている、という組み立てはそっくりです。
違いは、差し替える単位です。Javaでは、`new`で作ったオブジェクトを差し替えます。`MemoryStore`は、保存したデータを自分のなかに持っています。
Elixirで差し替えるのは、関数の集まりであるモジュールです。モジュールはデータを持てません。メモリに保存する実装を作るなら、データを持つプロセスが別に必要になります。

`FileStore`と`NullStore`は、同じ`save/2`と`load/1`を持ちます。
`store`には、オブジェクトではなくモジュールの名前が入っています。`store.save(...)`は、その名前のモジュールの関数を呼びます。

`:erlang.term_to_binary/1`は、Elixirの値をそのままバイト列に変える、Erlangの関数です。
読み戻す`binary_to_term/1`は、自分で保存したデータにだけ使ってください。外から届いたデータに使うと、大量のアトムなどを作られるおそれがあります。

`@impl true`は、「この関数は約束を実装している」という印です。
付けておくと、名前や引数の数を間違えたときに、コンパイラーが警告します。

### 約束を守らなくても、動いてしまう

`load/1`を書き忘れると、どうなるでしょうか。

<span class="listing-number">**サンプルコード8-3**　missing_callback.exs</span>

```elixir
defmodule Store do
  @callback save(id :: String.t(), value :: term()) :: :ok
  @callback load(id :: String.t()) :: {:ok, term()} | :error
end

defmodule HalfStore do
  @behaviour Store

  @impl true
  def save(_id, _value), do: :ok
end

IO.puts("警告は出るが、プログラムは動く")
```

実行結果：

```
警告は出るが、プログラムは動く
```

表示される警告：

```
    warning: function load/1 required by behaviour Store is not implemented (in module HalfStore)
```

出たのはエラーではなく、警告です。
Javaのインターフェイスと違い、実装が足りなくてもコンパイルは通ります。`load/1`を呼んだときに、はじめて`UndefinedFunctionError`になります。

警告を見逃さないために、CIでは`mix compile --warnings-as-errors`を使い、警告が出たら失敗させます。
第15章で、この設定を加えます。

第10章で学ぶGenServerも、ビヘイビアの1つです。
繰り返しや返事の処理はOTPが受け持ち、読者は決められた名前の関数だけを書きます。

## プロトコルでデータ型ごとに分ける

ビヘイビアでは、どのモジュールを使うかを、呼び出す側が決めました。
**プロトコル**では、渡した値の型によって、使われる実装が自動で決まります。

<span class="listing-number">**サンプルコード8-4**　protocol.exs</span>

```elixir
defprotocol Summary do
  @doc "一覧に出す、短い説明を返す"
  def text(value)
end

defmodule Poll do
  defstruct [:title, votes: %{}]
end

defimpl Summary, for: Poll do
  def text(poll), do: "#{poll.title}（#{map_size(poll.votes)}票）"
end

# 自分で作っていない型にも、あとから加えられる
defimpl Summary, for: Date do
  def text(date), do: "#{date.month}月#{date.day}日"
end

items = [
  struct(Poll, title: "昼食", votes: %{"花子" => "寿司"}),
  ~D[2026-12-26]
]

for item <- items, do: IO.puts(Summary.text(item))

try do
  Summary.text(Enum.random([42]))
rescue
  e in Protocol.UndefinedError -> IO.puts("実装がない: #{e.value}")
end
```

実行結果：

```
昼食（1票）
12月26日
実装がない: 42
```

`struct/2`は、構造体を作る関数です。同じファイルで定義した構造体を、モジュールの外で使うために、`%Poll{...}`の代わりに使いました。

`defprotocol`で関数を決め、`defimpl`で型ごとの実装を書きます。
注目したいのは`Date`です。標準ライブラリの型に、あとから処理を加えました。
Javaでは、既存のクラスにあとからインターフェイスを実装させることはできません。

実装のない型を渡すと、`Protocol.UndefinedError`になります。

構造体の種類が決まっていて増えないなら、プロトコルは要りません。
関数の節で`%Poll{}`と`%Date{}`を分ければ十分です。
ほかのモジュールやライブラリの利用者が、あとから型を増やせるようにしたいときに使います。

### 標準のプロトコルに参加する

`#{}`で値を埋め込めるのは、その型が`String.Chars`を実装しているからです。
自分の構造体にも加えられます。

<span class="listing-number">**サンプルコード8-5**　string_chars.exs</span>

```elixir
defmodule Tally do
  defstruct [:option, :count]

  defimpl String.Chars do
    def to_string(tally), do: "#{tally.option}: #{tally.count}票"
  end
end

defmodule Demo do
  def run do
    tally = %Tally{option: "寿司", count: 3}
    IO.puts("結果は #{tally}")
    IO.inspect(tally)
  end
end

Demo.run()

# リストもマップも範囲も、Enumerable を実装している
IO.inspect(Enum.map(1..3, &(&1 * 10)))
IO.inspect(Enum.map(%{"寿司" => 3}, fn {k, v} -> "#{k}#{v}" end))
```

実行結果：

```
結果は 寿司: 3票
%Tally{option: "寿司", count: 3}
[10, 20, 30]
["寿司3"]
```

`IO.inspect/1`の表示は変わりません。こちらは`Inspect`という別のプロトコルを使います。
利用者に見せる文字と、開発者が調べるための表示は、分かれているわけです。

`Enum`の関数がリストにも範囲にもマップにも使えるのは、それぞれが`Enumerable`を実装しているためです。
自分のコレクションに`Enumerable`を実装すれば、`Enum`の関数がそのまま使えます。

## 継承からの置き換え方

継承には、いくつかの目的が混ざっています。Elixirでは、目的ごとに別の書き方をします。

| 継承を使っていた目的 | Elixirでの書き方 |
|---|---|
| 共通の処理を使い回す | 普通のモジュールに関数を置き、呼び出す |
| 共通の項目を持たせる | 構造体の項目に、別の構造体を持つ |
| 途中の一部だけを変える | 変える部分を、関数かビヘイビアで受け取る |
| 型によって振る舞いを変える | 関数の節か、プロトコルで分ける |

多くの場合は、最初の行で済みます。
親クラスに置いていた便利なメソッドは、ただの関数になります。

わかりにくいのは3行目でしょう。全体の流れを親クラスが決め、一部を子クラスに任せる書き方です。

※ここではJavaで表現しますが、継承のある言語なら、同じように書けます。

<span class="listing-number">**サンプルコード8-6**　Notices.java</span>

```java
abstract class Notice {
    // 全体の流れは親クラスが決め、本文だけを子クラスに任せる
    String build(String title) {
        return "[QuickPoll] " + body(title);
    }

    abstract String body(String title);
}

class ClosedNotice extends Notice {
    String body(String title) { return title + "は終了しました"; }
}

class OpenedNotice extends Notice {
    String body(String title) { return title + "の受付を始めました"; }
}

void main() {
    IO.println(new OpenedNotice().build("昼食"));
    IO.println(new ClosedNotice().build("昼食"));
}
```

実行結果：

```
[QuickPoll] 昼食の受付を始めました
[QuickPoll] 昼食は終了しました
```

Elixirでは、任せる部分を、引数の関数にします。

<span class="listing-number">**サンプルコード8-6**　notices.exs</span>

```elixir
defmodule Notice do
  # 全体の流れはここで決め、本文は関数で受け取る
  def build(title, body), do: "[QuickPoll] " <> body.(title)

  def opened(title), do: "#{title}の受付を始めました"
  def closed(title), do: "#{title}は終了しました"
end

IO.puts(Notice.build("昼食", &Notice.opened/1))
IO.puts(Notice.build("昼食", &Notice.closed/1))
```

実行結果：

```
[QuickPoll] 昼食の受付を始めました
[QuickPoll] 昼食は終了しました
```

クラスを3つ作る代わりに、関数を3つ書きました。
継承では、`build`のなかで呼ばれる`body`がどれなのかを、子クラスまで追いかけて確かめます。
関数を渡す形なら、呼び出しの行に、使われる関数の名前が書いてあります。

任せる部分が2つ、3つと増えたら、ビヘイビアに切り替えます。

### useは、継承ではない

第1章の`Counter`には、`use Agent`という行がありました。
この先も、`use GenServer`や`use ExUnit.Case`がたびたび登場します。見た目は、継承の宣言に似ています。

`use`がするのは、相手のモジュールが用意したコードを、コンパイルのときに、その場所へ書き加えることです。
親子の関係は生まれません。書き加えられた関数は、自分のモジュールで書いたものと同じ扱いになります。

何が書き加えられるかは、相手しだいです。
`use GenServer`は、`@behaviour GenServer`の宣言と、監視下で起動するための`child_spec/1`などを加えます。
使う前に、IExで`h GenServer`のように調べる習慣を付けましょう。しくみは第16章で扱います。

自分のコードの共有に、`use`は必要ありません。読む人から見えないところに、コードが増えてしまいます。
関数を呼び出せば済まないかを、先に考えてください。

## QuickPollを育てる

結果の表示形式を、差し替えられるようにします。

<span class="listing-number">**サンプルコード8-7**　poll_output.exs</span>

```elixir
defmodule Formatter do
  @callback format([{String.t(), non_neg_integer()}]) :: String.t()
end

defmodule TextFormatter do
  @behaviour Formatter

  @impl true
  def format(results) do
    Enum.map_join(results, "\n", fn {o, n} -> "#{o}: #{n}票" end)
  end
end

defmodule CsvFormatter do
  @behaviour Formatter

  @impl true
  def format(results) do
    lines = Enum.map(results, fn {o, n} -> "#{o},#{n}" end)
    Enum.join(["option,votes" | lines], "\n")
  end
end

defmodule Output do
  # 省略できる指定で差し替える。普段は文字で出す
  def show(results, opts \\ []) do
    formatter = Keyword.get(opts, :formatter, TextFormatter)
    results |> formatter.format() |> IO.puts()
  end
end

results = [{"寿司", 3}, {"カレー", 1}]
Output.show(results)
Output.show(results, formatter: CsvFormatter)
```

実行結果：

```
寿司: 3票
カレー: 1票
option,votes
寿司,3
カレー,1
```

表示形式は、1つの関数を渡しても作れます。
ビヘイビアにしたのは、JSONやグラフなど、名前の付いた形式を増やしていくからです。設定ファイルに`CsvFormatter`と書いて選ぶこともできます。

指定を省略すると、`TextFormatter`が使われます。
普段の呼び出しは短いままで、変えたいときだけ`formatter:`を渡します。

保存先には、`behaviour.exs`の`Store`と同じ考え方を使います。
第18章でデータベースに保存するときも、投票の計算をする`Poll`には手を入れません。

## 本章のまとめ

本章では、継承を使わずに、関数・ビヘイビア・プロトコルで振る舞いを切り替える方法を学びました。

- 差し替える処理が1つなら、関数を渡す
- モジュールを選んで差し替えるなら、ビヘイビアで約束を決める
- 値の型で処理を選び、あとから型を増やすなら、プロトコルを使う
- `use`は継承ではなく、コンパイルのときにコードを書き加えるしくみである

## 章末演習

本章の演習課題は、GitHubリポジトリに用意しています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/exercises/chapter08/`</span>。
実際に手を動かしてコードを確認しながら理解を深めてください。

### 次のステップ

いよいよErlang VMの中心にある、プロセスの世界に入ります。
基礎課題が完了したら、次の章に進みましょう。
