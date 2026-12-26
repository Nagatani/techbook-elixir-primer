# <b>15章</b> <span>型と静的解析</span><small>漸進的型付けとの付き合い方</small>

## 本章の学習目標

- Elixir 1.20の型推論が見つける誤りと、見つけない誤りを区別できる
- `@spec`と`@type`で意図を文書にできる
- 静的解析の道具を開発の流れに組み込める

## 型を書かないのに、誤りがわかるのか

ここまでのコードには、変数や引数の型を書いてきませんでした。
Javaのように型を宣言する言語から来ると、不安になるところです。打ち間違いや、文字列と数字の取り違えは、動かすまでわからないのでしょうか。

Elixirは、長い間、動かすまで型の誤りがわからない言語でした。
その状況が、変わりつつあります。1.18からコンパイラーが型を推論して検査するようになり、1.20では、すべての関数の本体が検査の対象になりました。型の注釈は、書かなくて構いません。

ただし、見つかる誤りの範囲は、Javaとは違います。
何が見つかり、何が見つからないのかを、動かしながら確かめます。

## コンパイラーの型推論

次のコードには、誤りが2つと、怪しいところが1つあります。先に探してみてください。

<span class="listing-number">**サンプルコード15-1**　inferred.exs</span>

```elixir
defmodule Label do
  def votes(count) when is_integer(count), do: "#{count}票"

  # 文字列を、整数しか受け取らない関数に渡している
  def from_form, do: votes("3")

  # 上の節がすべてのリストに合うので、下の節には届かない
  def top([]), do: "まだ票がありません"
  def top(options) when is_list(options), do: hd(options)
  def top([only]), do: "全員一致で#{only}"

  # total は、整数にも文字列にもなる
  def message(count) do
    total = if count > 0, do: count, else: "なし"
    total + 1
  end
end

IO.puts(Label.votes(3))
IO.puts(Label.message(3))
```

実行結果：

```
3票
4
```

表示される警告：

```
    warning: the following clause is redundant:

        def top([only])

    it has type:

        dynamic(non_empty_list(term()))

    previous clauses have already matched on the following types:

        empty_list()
        empty_list() or non_empty_list(term(), term())

    warning: incompatible types given to votes/1:

        votes("3")

    given types:

        -binary()-

    but expected one of:

        integer()
```

警告は2つです。読み方は、どちらも同じです。

1. 最初の行で、何が問題なのかを知る
2. 続く部分で、実際の型と、期待される型を比べる
3. 最後に表示されるファイルと行番号で、場所を確かめる（上の表示では省いた）

1つ目の「redundant」は、決して選ばれない節があるという警告です。
上の2つの節が、空のリストと、すべてのリストを受け取ってしまいます。要素が1つのときだけ特別に扱うつもりなら、その節を先に書かなければなりません。第4章で見た、節の順番の誤りです。

2つ目の「incompatible types」は、型が合わないという警告です。
`votes/1`には、`when is_integer(count)`というガードがあります。コンパイラーは、ここから「整数しか受け取らない」と推論しました。`"3"`を渡せば、必ず失敗します。
型を宣言したわけではないのに、ガードとパターンが、型の情報として使われています。

どちらも警告なので、プログラムは動きました。
`from_form/0`は呼ばれていないので、失敗もしていません。警告を無視すると、いつか誰かが呼んだときに落ちます。

### 警告されなかった1か所

怪しいところは、`message/1`です。
`total`は、票があれば整数、なければ文字列の`"なし"`になります。文字列に1を足すと失敗するので、`Label.message(0)`を呼べば落ちます。

これには、警告が出ませんでした。
Elixirの型検査は、「必ず失敗する」と言い切れるときに警告します。`total`は整数の場合もあるので、うまくいく可能性が残っています。
「失敗するおそれがある」だけのコードまで警告すると、これまで正しく動いてきた多くのコードが、警告だらけになってしまうからです。

## dynamicの意味

コンパイラーが、型を決めきれない値もあります。
外から届くデータは、その代表です。

<span class="listing-number">**サンプルコード15-2**　dynamic.exs</span>

```elixir
defmodule Import do
  # JSONの中身は、実行するまでわからない
  def total(json) do
    data = JSON.decode!(json)
    data["寿司"] + data["カレー"]
  end
end

IO.puts(Import.total(~s({"寿司": 3, "カレー": 1})))

try do
  Import.total(~s({"寿司": "3", "カレー": 1}))
rescue
  e in ArithmeticError -> IO.puts("失敗: #{Exception.message(e)}")
end
```

実行結果：

```
4
失敗: bad argument in arithmetic expression
```

`JSON.decode!/1`の結果に何が入っているかは、JSONの中身しだいです。
このような値を、型検査では`dynamic()`として扱います。「どんな型かわからないので、実行したときに確かめる」という意味です。
2つ目のJSONでは、寿司の票が文字列だったので、足し算が失敗しました。警告は、出ようがありません。

型を宣言する言語でも、外から来るデータについては、事情は同じです。

※ここではJavaで表現しますが、どんな値でも入る型を持つ言語なら、同じ問題があります。

<span class="listing-number">**サンプルコード15-2**　Casting.java</span>

```java
// どんな値でも入る型から、使うときに取り出す
int total(Map<String, Object> data) {
    return (Integer) data.get("寿司") + (Integer) data.get("カレー");
}

void main() {
    IO.println(total(Map.of("寿司", 3, "カレー", 1)));
    try {
        total(Map.of("寿司", "3", "カレー", 1));
    } catch (ClassCastException e) {
        IO.println("失敗: ClassCastException");
    }
}
```

実行結果：

```
4
失敗: ClassCastException
```

`Object`から取り出すときに`(Integer)`と書くのは、「ここは整数のはずだ」という、書いた人の宣言です。
コンパイラーは信じるしかなく、違っていれば、実行したときに失敗します。

大きな違いは、それ以外の場所にあります。

| 比べる点 | Java | Elixir 1.20 |
|---|---|---|
| 型の情報 | 書く人が宣言する | パターン、ガード、使い方から推論する |
| 合わないと断言できる | コンパイルエラー | 警告 |
| 合わないおそれがある | コンパイルエラー（キャストが必要） | 警告しない |
| 外から来るデータ | 実行時の失敗 | 実行時の失敗 |
| `null`や`nil`の取り違え | 見つからない | 必ず失敗するときだけ警告する |

Javaは、正しいと確かめられないコードを通しません。Elixirは、間違いだと確かめられたコードを知らせます。
Elixirで警告が出ないことは、型が正しいという保証にはなりません。

TypeScriptを使ってきた人は、`any`に近いと感じるでしょう。
`any`は、いったん使うと、その先の検査がすべて止まります。Elixirの`dynamic()`は、使い方から型を絞り込み続けます。`dynamic()`の値でも、足し算に使った変数を、続けて`String.length/1`に渡せば、警告されます。

### 型の検査が働きやすい書き方

コンパイラーに多くを見つけてもらうには、値の形を、早いうちにはっきりさせます。

- 関数の引数で、`%Poll{} = poll`のように構造体の名前を書く。項目の打ち間違いが見つかる
- 必ずあるキーは、`map[:key]`ではなく`map.key`で読む
- 外から来たデータは、入り口で検証し、構造体に変えてから内側に渡す

3つ目が、特に大切です。
JSONやフォームの値を、マップのまま奥まで渡すと、失敗する場所が、原因から遠くなります。
第18章では、この入り口の検証を、Ectoのチェンジセットで行います。

## typespecで意図を伝える

関数の引数と戻り値の型は、`@spec`で書けます。**typespec**と呼ばれる書き方です。
第12章から使っている`QuickPoll.Poll`には、はじめから付けてあります。

<span class="listing-number">**サンプルコード15-4**　quick_poll/lib/quick_poll/poll.ex（抜粋）</span>

```elixir
  @type t :: %__MODULE__{
          title: String.t(),
          options: [String.t()],
          status: :open | :closed,
          votes: %{optional(String.t()) => String.t()}
        }
```

<span class="listing-number">**サンプルコード15-4**　quick_poll/lib/quick_poll/poll.ex（抜粋）</span>

```elixir
  @spec vote(t(), String.t(), String.t()) ::
          {:ok, t()} | {:error, :closed | :unknown_option}
```

`@type t`は、このモジュールの構造体の型に付けた名前です。`t`という名前にするのは慣習で、外からは`QuickPoll.Poll.t()`と書きます。
`@spec vote(...)`は、受け取る3つの引数と、戻り値を表します。`{:ok, 投票}`か、2種類の失敗の理由のどちらかを返す、と読みます。

戻り値の失敗の理由まで書いてあるので、使う側は、コードを読まずに、何に備えればよいかがわかります。
IExで`h QuickPoll.Poll.vote`と打つと、説明と一緒に表示されます。エディターも、この情報を使って補完します。

よく使う型を挙げておきます。

| 書き方 | 意味 |
|---|---|
| `String.t()` | 文字列 |
| `integer()`、`non_neg_integer()` | 整数、0以上の整数 |
| `[String.t()]` | 文字列のリスト |
| `%{optional(String.t()) => integer()}` | 文字列から整数へのマップ |
| `:ok \| {:error, atom()}` | どちらか |
| `term()` | どんな値でも |

### 書いた内容は、コンパイラーが確かめるわけではない

`@spec`は、Javaの型宣言とは違います。わざと、間違った説明を書いてみます。

<span class="listing-number">**サンプルコード15-3**　wrong_spec.exs</span>

```elixir
defmodule Count do
  # 説明では整数を返すことになっているが、実際は文字列を返す
  @spec total([integer()]) :: integer()
  def total(votes), do: "#{Enum.sum(votes)}票"
end

IO.puts(Count.total([3, 1]))
```

実行結果：

```
4票
```

整数を返すと書いてあるのに、文字列を返しています。それでも警告は出ず、動いてしまいました。
Elixir 1.20の型検査は、`@spec`を見ていません。推論と`@spec`は、別々のしくみです。

`@spec`は、人とエディターのための文書であり、次に紹介するDialyzerのための材料です。
Elixirの開発チームは、推論とつながる新しい型の書き方を検討しています。今後のバージョンで変わる見込みのある部分なので、更新の案内に目を通しておきましょう。

すべての関数に付ける必要はありません。
ほかのモジュールから呼ばれる、入り口の関数から付けていくと、手間に見合う効果があります。

## CredoとDialyzer

コンパイラーの外にも、コードを調べる道具があります。どちらもライブラリなので、`mix.exs`に加えて使います。

<span class="listing-number">**サンプルコード15-4**　quick_poll/mix.exs（抜粋）</span>

```elixir
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false}
```

`only: [:dev, :test]`は、開発とテストのときだけ使うという指定です。公開するプログラムには含まれません。
ライブラリの加え方は、第16章でくわしく説明します。

### 書き方を調べるCredo

**Credo**は、読みやすさや、間違えやすい書き方を調べます。`mix credo`で実行します。
QuickPollを調べたとき、実際に次の指摘を受けました。

```
┃ [R] ↘ Do not use parentheses when defining a function which has no arguments.
┃       lib/quick_poll/application.ex:41:8
┃ [W] ↗ Logger metadata key poll_id not found in Logger config.
┃       lib/quick_poll/notifier/webhook.ex:37:80
```

1つ目は、引数のない関数の定義に、`()`が付いているという指摘です。動きには影響しません。
2つ目は、本物の間違いでした。ログに投票のidを付けたつもりが、設定に書いていなかったので、表示されていませんでした。

指摘の先頭の文字は、種類を表します。`[W]`は間違いにつながりやすいもの、`[R]`は読みやすさ、`[D]`は設計についてです。
すべてに従う必要はありません。`mix credo explain`のあとに指摘の場所を付けると、理由の説明を読めます。納得できないものは、設定で外せます。

### 型の矛盾を探すDialyzer

**Dialyzer**は、Erlangに付属する解析の道具です。Elixirからは、`dialyxir`を通して`mix dialyzer`で使います。
プログラム全体の関数のつながりを調べ、`@spec`との食い違いも見つけます。

`close/1`の`@spec`を、`{:ok, t()}`を返すという、間違った内容に変えて実行してみます。

```
lib/quick_poll/poll.ex:58:invalid_contract
The @spec for the function does not match the success typing of the function.

Function:
QuickPoll.Poll.close/1

Success typing:
(%QuickPoll.Poll{:status => _, _ => _})
  :: %QuickPoll.Poll{:status => :closed, _ => _}

But the spec is:
(t()) :: {:ok, t()}
```

コンパイラーが見つけなかった食い違いが、見つかりました。
関数の本体から推論した型と、`@spec`に書いた型が、どこにも重ならないという指摘です。

初回は、標準ライブラリの解析に数分かかります。結果は保存されるので、2回目からは速くなります。
Dialyzerも、確実な矛盾だけを報告します。何も出なかったからといって、`@spec`がすべて正しいとは限りません。

どこまで使うかは、規模で決めてよいでしょう。
小さなプロジェクトなら、コンパイラーの警告とテストで始められます。`@spec`を多く書き、複数人で長く育てるなら、Dialyzerも加える価値があります。

## QuickPollを育てる

道具がそろったので、変更のたびに自動で確かめるしくみを作ります。
GitHub Actionsの設定を、プロジェクトに加えます。

<span class="listing-number">**サンプルコード15-4**　quick_poll/.github/workflows/ci.yml</span>

```yaml
name: CI
on: [push, pull_request]

jobs:
  check:
    runs-on: ubuntu-latest
    env:
      MIX_ENV: test
    steps:
      - uses: actions/checkout@v7
      - uses: erlef/setup-beam@v1
        with:
          elixir-version: "1.20.5"
          otp-version: "29.2.1"
      - run: mix deps.get --check-locked
      # 整形されているか
      - run: mix format --check-formatted
      # 警告を、エラーとして扱う
      - run: mix compile --warnings-as-errors
      - run: mix credo
      - run: mix test --warnings-as-errors
```

上から順に、依存関係、整形、警告、書き方、テストを確かめます。
速く終わり、直しやすいものを先に並べました。どれかが失敗すると、そこで止まります。

`--warnings-as-errors`は、1つでも警告があれば失敗させる指定です。
第8章で、`@callback`の実装を忘れても、警告だけで動いてしまうことを見ました。本章の型の警告も同じです。警告をエラーとして扱えば、見逃したまま公開することを防げます。
ローカルでは警告のまま動かせるので、書いている途中で手が止まることもありません。

これは、これから5部で組み立てる、完成形のプロジェクト`sample-code/quick_poll/`に入れてある設定です。
次の章では、このプロジェクトから、外部のサービスへの通知を取り上げます。

## 本章のまとめ

本章では、型の注釈を書かずに受けられる検査と、それを補う道具を学びました。

- コンパイラーは、パターンやガードから型を推論し、必ず失敗するコードを警告する
- 警告がないことは、型が正しいことの保証ではない
- 外から来たデータは、入り口で検証し、構造体に変えてから使う
- `@spec`は文書であり、コンパイラーは確かめない。食い違いはDialyzerで見つける
- 整形、警告、Credo、テストをCIに並べ、警告をエラーとして扱う

## 章末演習

本章の演習課題は、GitHubリポジトリに用意しています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/exercises/chapter15/`</span>。
実際に手を動かしてコードを確認しながら理解を深めてください。

### 次のステップ

既存のライブラリを活用し、`use`やDSLの裏側にあるマクロを読み解きます。
基礎課題が完了したら、次の章に進みましょう。
