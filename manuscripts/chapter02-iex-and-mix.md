# <b>2章</b> <span>IExとMixで進める開発</span><small>試す・まとめる・確かめるの基本サイクル</small>

## 本章の学習目標

- IExで式を試し、ドキュメントを引ける
- Mixでプロジェクトを作り、コンパイルとテストを実行できる
- コードの整形と依存関係の追加の流れを説明できる

## 毎日、どんな手順で書いているのか

新しい言語では、文法より先に、道具の使い方で手が止まりがちです。
どこで試し、どこに保存し、どう確かめるのでしょうか。

Elixirの開発は、3つの動きの繰り返しです。

1. IExで、小さな式を試す
2. わかったことを、Mixプロジェクトの関数にまとめる
3. テストを実行して確かめる

必要な道具は、Elixirと一緒にインストールされています。
ビルドツールやテストのライブラリを選ぶところから始めなくて済みます。

JavaならMavenかGradle、JavaScriptならnpmとテスト用のライブラリ、と組み合わせを決めるところです。
Elixirでは、ほぼ全員が同じ道具を使います。ほかの人のプロジェクトを開いても、使うコマンドは変わりません。

## IExで式を試す

ターミナルで`iex`と入力すると、対話環境のIExが起動します。
式を入力すると、すぐに結果が返ります。

```
iex(1)> String.length("投票")
2
iex(2)> v() * 10
20
```

`v()`は、直前の結果を取り出す関数です。`v(1)`のように番号を渡すと、その行の結果を取り出せます。
変数に入れておけば、あとの行でも使えます。

`java`や`node`にも対話環境はありますが、Elixirの開発では、使う頻度がずっと高くなります。
関数が、渡された値だけで結果を決めることが多く、1つだけ取り出して試しやすいからです。
あとの章では、動いているアプリケーションのなかを、IExから調べる使い方も出てきます。

知らない関数は、`h`で調べます。ブラウザーを開く必要はありません。

```
iex(3)> h String.trim/1

                                def trim(string)

  @spec trim(t()) :: t()

Returns a string where all leading and trailing Unicode whitespaces have been
removed.

## Examples

    iex> String.trim("\n  abc\n  ")
    "abc"
```

値の種類がわからないときは、`i`を使います。

```
iex(4)> i :open
Term
  :open
Data type
  Atom
Reference modules
  Atom
Implemented protocols
  IEx.Info, Inspect, JSON.Encoder, List.Chars, String.Chars
```

`Reference modules`は、その値を扱う関数が入っているモジュールです。
次に`h Atom`と打てば、できることがわかります。
モジュール名のあとに`.`まで入力して`Tab`キーを押すと、関数の一覧も出ます。

### 入力が終わらなくなったら

かっこや`end`を閉じ忘れると、IExは続きを待ち、何を打っても結果が出なくなります。
行の先頭から`#iex:break`と入力すると、書きかけの式を捨てて戻れます。

## スクリプトとモジュール

試した式は、ファイルに残します。Elixirのファイルには、2つの種類があります。

| 拡張子 | 使い方 | 主な用途 |
|---|---|---|
| `.exs` | `elixir ファイル名`で、その場で実行する | 小さな道具、設定、テスト |
| `.ex` | コンパイルして、結果をファイルに保存する | アプリケーションの本体 |

どちらも同じ言語で、`.exs`もメモリのなかでコンパイルされてから動きます。
違いは、コンパイルの結果をファイルに残すかどうかです。

次のスクリプトは、モジュールを1つ定義して呼び出します。

<span class="listing-number">**サンプルコード2-1**　greeting.exs</span>

```elixir
defmodule Greeting do
  def hello(name), do: "こんにちは、#{name}さん"
end

IO.puts(Greeting.hello("花子"))
```

実行結果：

```
こんにちは、花子さん
```

関数は、必ずモジュールのなかに書きます。
モジュールは、関数をまとめて名前を付ける入れ物です。クラスに似て見えるので、比べてみましょう。

※ここではJavaで表現しますが、クラスのある言語なら、似た書き方になります。

<span class="listing-number">**サンプルコード2-1**　Greeting.java</span>

```java
class Greeting {
    static String hello(String name) {
        return "こんにちは、" + name + "さん";
    }

    static void main() {
        IO.println(Greeting.hello("花子"));
    }
}
```

実行結果：

```
こんにちは、花子さん
```

Elixirの関数は、Javaでいえば、すべて`static`メソッドのようなものです。
モジュールから`new`でオブジェクトを作ることはできず、モジュールが値を覚えておくこともありません。
`return`も、引数の型の宣言もないことに気づいたでしょうか。どちらも、第3章と第4章で説明します。

Javaと違い、モジュール名とファイル名をそろえる決まりはなく、1つのファイルに複数のモジュールを置けます。
本体のコードでは、慣習として1ファイルに1モジュールとし、`QuickPoll.Poll`なら`lib/quick_poll/poll.ex`に置きます。

IExで`c "greeting.exs"`と打つと、ファイルを読み込み、`Greeting.hello("太郎")`のように続きを試せます。

本書のサンプルコードの多くは、1つの`.exs`で動く形にしています。章ごとのしくみに集中するためです。

## Mixプロジェクトの構成

複数のファイルで作るときは、Mixを使います。
Mixは、プロジェクトの作成、コンパイル、テスト、ライブラリの取得を受け持つ道具です。

```bash
mix new quick_poll
cd quick_poll
```

作られるファイルの役割は、次のとおりです。

| ファイル | 役割 | Mavenでの対応 |
|---|---|---|
| `mix.exs` | プロジェクトの設定と依存関係 | `pom.xml` |
| `lib/` | 本体のコード | `src/main/java` |
| `test/` | テスト | `src/test/java` |
| `.formatter.exs` | 整形の設定 | 標準では、ない |

npmなら、`mix.exs`は`package.json`にあたります。
設定ファイルも、Elixirのコードで書かれています。

<span class="listing-number">**サンプルコード2-2**　quick_poll/mix.exs（抜粋）</span>

```elixir
  def project do
    [
      app: :quick_poll,
      version: "0.1.0",
      elixir: "~> 1.20",
      start_permanent: Mix.env() == :prod,
      deps: deps()
    ]
  end
```

`elixir: "~> 1.20"`は、1.20以上、2.0未満で動くという指定です。
`app:`はアプリケーションの名前、`version:`はそのバージョンです。
`start_permanent:`は、本番の環境で、アプリケーションの中心が止まったらErlang VMごと終了させる指定です。いまは、そのままにしておきます。

Mixには、環境という考え方があります。普段は`dev`、`mix test`では`test`、公開するときは`prod`です。
環境によって、使うライブラリや設定を変えられます。

ライブラリを使うときは、`deps`のなかに名前とバージョンを書き、`mix deps.get`で取得します。
実際に決まったバージョンは`mix.lock`に記録されます。このファイルもGitに入れると、誰の環境でも同じバージョンになります。
外部のライブラリは、第16章から使います。

プロジェクトの関数を試すときは、`iex -S mix`で起動します。
コードを直したら、IExのなかで`recompile()`と打てば、起動し直さずに新しいコードで試せます。

ElixirとErlang/OTPのバージョンをプロジェクトごとにそろえる方法は、付録A「開発環境の構築」にまとめています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/appendix/environment-setup/`</span>。

## 整形・テスト・ドキュメントの流れ

コードを書いたら、次の2つを実行します。

```bash
mix format
mix test
```

`mix format`は、コードを決まった形に書き直します。
改行や空白の流儀は、ほとんど選べません。そのおかげで、チームで書き方を議論せずに済みます。

`mix test`は、`test/`にある`_test.exs`で終わるファイルを実行します。
1つのファイルだけなら`mix test test/quick_poll_test.exs`、失敗したものだけをもう一度なら`mix test --failed`です。

エディターには、保存したときに`mix format`を実行する設定を入れておくと、整形のことを忘れられます。

もう1つ、Elixirらしい習慣があります。
関数の説明に書いた例を、そのままテストにする**doctest**です。次の節で使ってみましょう。

## QuickPollを育てる

`mix new`が作った`lib/quick_poll.ex`を、投票の結果を表示する関数に書き換えます。

<span class="listing-number">**サンプルコード2-2**　quick_poll/lib/quick_poll.ex</span>

```elixir
defmodule QuickPoll do
  @moduledoc """
  みんなで選ぶための投票アプリ。
  """

  @doc """
  得票数を、画面に出す文字列にする。

  ## Examples

      iex> QuickPoll.label("寿司", 3)
      "寿司: 3票"

      iex> QuickPoll.label("カレー", 0)
      "カレー: まだ票がありません"

  """
  def label(option, 0), do: "#{option}: まだ票がありません"
  def label(option, votes), do: "#{option}: #{votes}票"
end
```

`label`の行が2つあるのは、書き間違いではありません。
票が`0`のときと、それ以外のときを分けています。くわしくは第4章で説明します。

`@doc`のなかの`iex>`で始まる行が、使い方の例です。その下に、期待する結果を書きます。
テストのほうは、`doctest QuickPoll`の1行で、これらの例をすべて確かめます。

<span class="listing-number">**サンプルコード2-2**　quick_poll/test/quick_poll_test.exs</span>

```elixir
defmodule QuickPollTest do
  use ExUnit.Case
  doctest QuickPoll

  test "選択肢の名前と票数を並べる" do
    assert QuickPoll.label("そば", 12) == "そば: 12票"
  end
end
```

`mix test`を実行すると、doctestが2件、テストが1件成功します。

```
Result: 3 passed (2 doctests, 1 test)
```

例の結果をわざと`"寿司: 3"`に変えると、次のように失敗します。

```
  1) doctest QuickPoll.label/2 (1) (QuickPollTest)
     test/quick_poll_test.exs:3
     Doctest failed
     doctest:
       iex> QuickPoll.label("寿司", 3)
       "寿司: 3"
     code:  QuickPoll.label("寿司", 3) === "寿司: 3"
     left:  "寿司: 3票"
     right: "寿司: 3"
```

`left`が実際の値、`right`が例に書いた値です。
関数だけを直して説明を直し忘れても、テストが教えてくれます。

コメントに書いた使用例は、コードが変わると、いつの間にか嘘になります。
doctestは、それをしくみで防ぎます。`h QuickPoll.label`で表示される説明にも、同じ例が載ります。
1つの例が、説明とテストの両方の役割を果たすわけです。

doctestは、使い方を示す例に向いています。
細かい条件をすべて並べると、説明として読みにくくなります。そちらは、`test/`に普通のテストとして書きましょう。

第3章から第13章までは、しくみを1つずつ`.exs`で確かめます。
QuickPollも、しばらくは1ファイルのまま育て、第12章でMixプロジェクトに組み立てます。

## つまずきやすいところ

どの言語でも、はじめのうちは、エラーを直すことに多くの時間を使います。
関数型の言語Haskellの授業を調べた研究があります。学生の誤りの大半は、わずか3種類のエラー表示に集まっていました。しかも、その表示の意味は、よく理解されていなかったそうです<span class="footnote">V. Tirronenほか「Understanding beginners' mistakes with Haskell」（2015年）`https://doi.org/10.1017/S0956796815000179`</span>。
先に読み方を覚えておくと、この先のどの章でも役に立ちます。

### 見る場所は、3つだけ

`String.length`を、`String.lenght`と打ち間違えたスクリプトを動かしてみます。

```
** (UndefinedFunctionError) function String.lenght/1 is undefined or private. Did you mean:

    * length/1

    (elixir 1.20.5) String.lenght("昼食")
    typo.exs:3: Report.show/1
    typo.exs:7: (file)
```

全部を読む必要はありません。次の順に見ます。

1. **1行目のかっこのなか**が、エラーの種類。ここでは、「そういう名前の関数はない」という`UndefinedFunctionError`
2. **その後ろの文**が、くわしい説明。`Did you mean:`（もしかして）の下に、近い名前の候補が出ることもある
3. **下に並ぶ行のうち、自分のファイル名があるいちばん上の行**が、直す場所。ここでは`typo.exs`の3行目

下に並ぶ行は、呼び出しの履歴です。Javaのスタックトレースと同じで、上ほど新しい呼び出しです。
かっこのなかに`elixir`や`stdlib`とある行は、標準ライブラリの内側なので、読み飛ばして構いません。

### 動く前のエラーと、動いてからのエラー

エラーには、コンパイルの段階で見つかるものと、動かしてはじめて起こるものがあります。
変数名を打ち間違えると、プログラムは1行も動かないうちに止まります。

```
    error: undefined variable "titel"
    │
  2 │ IO.puts(titel)
    │         ^^^^^
    │
    └─ undef.exs:2:9
```

`^^^^^`が、問題の場所を指しています。`2:9`は、2行目の9文字目という意味です。

少しわかりにくいのが、`end`を書き忘れたときです。

```
** (TokenMissingError) token missing on noend.exs:6:18:
    error: missing terminator: end
    │
  1 │ defmodule Report do
    │                  └ unclosed delimiter
 ...
  6 │ Report.show("昼食")
    │                  └ missing closing delimiter (expected "end")
```

ファイルの最後の行が指されていますが、間違いはそこにはありません。最後まで探しても`end`が足りなかった、と言っているだけです。
`unclosed delimiter`が指す1行目の`do`から順に、対応する`end`があるかを確かめます。
先に`mix format`を実行できるくらいの短い単位で書き進めると、足りない場所を探す範囲が狭くなります。

### 最初の数週間で、よく出会うもの

いまは眺めるだけで構いません。出会ったときに、この表に戻ってきてください。

| 種類 | 意味 | まず疑うこと |
|---|---|---|
| `UndefinedFunctionError` | その関数がない | 名前の打ち間違い、引数の数、`defp`になっていないか |
| `MatchError` | `=`の左右の形が合わない（第3章） | 右側に`{:error, ...}`が来ていないか |
| `FunctionClauseError` | どの節にも合わない（第4章） | 渡した値が`nil`になっていないか |
| `KeyError` | そのキーがない（第6章） | キーの打ち間違い、文字列のキーとの取り違え |
| `Protocol.UndefinedError` | その型には使えない処理（第8章） | リストのつもりの値が、別の型になっていないか |

それぞれの原因と直し方は、付録C「Elixirのよくあるエラーと対処法」にまとめています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/appendix/common-errors/`</span>。

## 本章のまとめ

本章では、IExで試し、Mixでまとめ、テストで確かめる開発の流れを学びました。

- 知らない関数は`h`、値の種類は`i`で調べる
- その場で動かすなら`.exs`、本体のコードは`.ex`に書く
- 保存したら`mix format`、続けて`mix test`を実行する
- 使い方の例は、doctestで正しさを保つ
- エラーは、種類、説明、自分のファイルの行の順に見る

## 章末演習

本章の演習課題は、GitHubリポジトリに用意しています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/exercises/chapter02/`</span>。
実際に手を動かしてコードを確認しながら理解を深めてください。

### 次のステップ

代入と似て見える`=`の本当の意味から、Elixirの考え方に入ります。
基礎課題が完了したら、次の章に進みましょう。
