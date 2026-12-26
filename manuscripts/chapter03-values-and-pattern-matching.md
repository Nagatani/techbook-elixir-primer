# <b>3章</b> <span>値とパターンマッチ</span><small>=は代入ではない</small>

## 本章の学習目標

- `=`をパターンマッチとして読める
- 値の不変性と、変数の再束縛の違いを説明できる
- タプル・リスト・アトムを使い分けられる

## 値を書き換えずに、どう書くのか

Elixirの値は、一度作ると変わりません。
リストに要素を足すメソッドも、オブジェクトの項目を書き換える文もありません。
それでどうやってプログラムを書くのか、というのが、最初に抱く疑問でしょう。

答えは、書き換える代わりに新しい値を作り、必要な部分を取り出して次へ渡すことです。
本章では、値の種類を確かめてから、取り出すための道具であるパターンマッチを学びます。
この道具は、関数、エラー処理、プロセスの受信まで、本書のすべての章で使います。

不便になるだけに思えますが、見返りがあります。
渡した値が書き換わらないので、関数の呼び出しの前後で、手元の値を疑わなくてよくなります。
第3部では、この性質が、複数のプロセスを安全に動かす土台になります。

## 基本の値とアトム

数値、文字列、真偽値は、ほかの言語とほとんど同じ感覚で使えます。
違うところを、まとめて確かめましょう。

<span class="listing-number">**サンプルコード3-1**　values.exs</span>

```elixir
IO.inspect(10 / 2, label: "10 / 2")
IO.inspect(div(10, 3), label: "div(10, 3)")
IO.inspect(rem(10, 3), label: "rem(10, 3)")

IO.inspect(is_atom(:open), label: ":open はアトム")
IO.inspect(is_atom(true), label: "true はアトム")
IO.inspect(is_atom(nil), label: "nil はアトム")

# 偽として扱われるのは、false と nil だけ
IO.puts(if(0, do: "0は真", else: "0は偽"))
IO.puts(if("", do: "空文字列は真", else: "空文字列は偽"))
```

実行結果：

```
10 / 2: 5.0
div(10, 3): 3
rem(10, 3): 1
:open はアトム: true
true はアトム: true
nil はアトム: true
0は真
空文字列は真
```

`/`は、割り切れても小数を返します。整数がほしいときは`div/2`と`rem/2`を使います。
`div/2`の`/2`は割り算ではなく、引数が2つという意味です。Elixirでは、関数をこのように名前と引数の数で呼び分けます。

`:open`のように、コロンで始まる値が**アトム**です。
名前そのものが値で、状態や種類を表すのに使います。Javaの列挙型の定数を、宣言せずに書けるようなものです。
`true`、`false`、`nil`も、実はアトムです。

条件式で偽になるのは、`false`と`nil`だけです。
`0`や空文字列が偽になる言語から来た人は、`if`の条件に気をつけてください。

`==`は、値が等しいかを比べます。文字列でもリストでも、中身が同じなら`true`です。
Javaのように、参照を比べる`==`と、中身を比べる`equals`を使い分ける必要はありません。
書き換えられない値では、「同じもの」と「中身が等しいもの」を区別する意味がないからです。

整数には、大きさの上限がありません。桁があふれて、負の数になることはありません。

アトムには注意点が1つあります。作ったアトムは、プログラムが終わるまで消えません。
利用者が入力した文字列をアトムに変換すると、増え続けて、いつかErlang VM全体が止まります。
種類が決まっている名前にはアトム、外から来る値には文字列を使いましょう。

## 文字列とリスト

文字列は二重引用符で囲み、`#{}`で値を埋め込みます。

<span class="listing-number">**サンプルコード3-2**　strings.exs</span>

```elixir
title = "投票"
IO.puts("#{title}の文字数: #{String.length(title)}")
IO.puts("#{title}のバイト数: #{byte_size(title)}")
IO.puts("つなげる: " <> title <> "を開始")

# 整数のリストが、文字として表示されることがある
IO.inspect([72, 105])
IO.inspect([72, 105] == ~c"Hi", label: "同じ値か")
IO.inspect([72, 105], charlists: :as_lists)
```

実行結果：

```
投票の文字数: 2
投票のバイト数: 6
つなげる: 投票を開始
~c"Hi"
同じ値か: true
[72, 105]
```

文字列の中身は、UTF-8のバイト列です。
文字列をつなげるのは、`+`ではなく`<>`です。`+`は数だけに使います。
文字数は`String.length/1`、バイト数は`byte_size/1`で調べます。日本語では、2つの値が大きく変わります。

`[72, 105]`が`~c"Hi"`と表示されました。間違いではありません。
Erlangでは、文字コードのリストで文字列を表します。そのなごりで、表示できる文字のコードだけが並んだリストは、文字として表示されます。
値は整数のリストのままです。数値を集計していて急に文字が現れたら、この表示を思い出してください。

## タプルとリストを使い分ける

複数の値をまとめる基本の道具は、2つあります。

| 種類 | 書き方 | 向いている使い方 |
|---|---|---|
| タプル | `{:ok, 42}` | 個数と並びの意味が決まっている組 |
| リスト | `["カレー", "寿司"]` | 同じ種類の値を、いくつでも並べる |

`{:ok, 値}`や`{:error, 理由}`のように、先頭のアトムで種類を示すタプルは、Elixirのいたるところに出てきます。

リストは配列ではなく、先頭から順につながった構造です。
先頭に足すのは一瞬ですが、長さを数えたり、途中の要素を読んだりするには、前から順にたどります。
くわしくは第5章で扱います。

タプルは、要素が3つか4つまでの、小さな組に向いています。
それより多くなると、何番目が何だったかを覚えていられません。名前を付けて持てるマップや構造体を、第6章で学びます。

代入や分岐の書き方の違いは、付録B「他言語との対応表」にもまとめています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/appendix/language-comparison/`</span>。

## 変わらない値と再束縛

まず、値が書き換わる言語では何が起こるかを見ておきます。

※ここではJavaで表現しますが、PythonやJavaScriptのリストや配列でも、同じことが起こります。

<span class="listing-number">**サンプルコード3-3**　Shared.java</span>

```java
// 数えるだけのつもりのメソッドが、渡されたリストを書き換えている
int countWithDefault(List<String> options) {
    options.add("その他");
    return options.size();
}

void main() {
    var options = new ArrayList<>(List.of("カレー", "寿司"));
    IO.println("数: " + countWithDefault(options));
    IO.println("呼び出したあと: " + options);
}
```

実行結果：

```
数: 3
呼び出したあと: [カレー, 寿司, その他]
```

数を調べるだけのつもりのメソッドが、呼び出した側のリストに「その他」を足してしまいました。
短いプログラムなら、すぐに気づきます。しかし、呼び出しが何段にも重なると、どこで変わったのかを探すのは大変です。
そこで、渡す前にコピーしたり、書き換えられないリストに変換したりして守ることになります。

Elixirでは、この失敗が起こりません。`limit`の表示が、2行でどう違うかを予想してみてください。

<span class="listing-number">**サンプルコード3-3**　rebind.exs</span>

```elixir
options = ["カレー", "寿司"]
more = ["ラーメン" | options]
IO.inspect(options, label: "options")
IO.inspect(more, label: "more")

# 関数は、作られた時点の値を覚えている
limit = 10
show_limit = fn -> "上限は#{limit}票" end
limit = 20

IO.puts("いまの limit: #{limit}")
IO.puts(show_limit.())
```

実行結果：

```
options: ["カレー", "寿司"]
more: ["ラーメン", "カレー", "寿司"]
いまの limit: 20
上限は10票
```

`["ラーメン" | options]`は、`options`の先頭に要素を足した、別のリストを作ります。
元の`options`は変わりません。全体をコピーするわけでもなく、新しいリストは元のリストを自分の続きとして使います。どちらも変わらないので、安心して共有できるのです。

`limit = 20`は、エラーになりません。値が変わらないと言ったのに、おかしいと感じるでしょうか。
変わったのは値ではなく、`limit`という名前が指す先です。これを**再束縛**と呼びます。
紙に書いた値を消して書き直すのではなく、名札を別の紙に付け替える、と考えてください。元の紙は、そのまま残っています。
`show_limit`は、作られた時点の`10`を覚えているので、あとの再束縛に影響されません。

Javaのラムダ式は、書き換えられる変数を外から取り込めず、コンパイルエラーになります。
Elixirでは取り込めますが、取り込まれるのは変数ではなく、その時点の値です。

この性質のおかげで、関数に渡した値が知らないうちに変わる心配がありません。
防ぐためのコピーも、書き換え禁止の宣言も要らなくなります。

## パターンマッチで分解する

Elixirの`=`は、代入ではありません。左と右の形を合わせる操作です。
合えば、左側の名前に、右側の対応する部分が束縛されます。

<span class="listing-number">**サンプルコード3-4**　match.exs</span>

```elixir
result = {:ok, %{title: "昼食", options: ["カレー", "寿司"]}}

{:ok, poll} = result
IO.puts("題名: #{poll.title}")

# 必要な場所だけに名前を付ける。_ は、値を使わないという印
{_, %{options: [first | rest]}} = result
IO.puts("先頭: #{first}")
IO.inspect(rest, label: "残り")

# 空のマップのパターンは、どのマップにも合う
%{} = %{title: "昼食"}
IO.puts("%{} は、中身のあるマップにも合う")
```

実行結果：

```
題名: 昼食
先頭: カレー
残り: ["寿司"]
%{} は、中身のあるマップにも合う
```

ネストした値から、必要な場所だけを1行で取り出せました。
`result`から`get`で順に取り出すのではなく、データの形を、そのまま左側に書いています。
リストの`[first | rest]`は、先頭の要素と、残りのリストに分けるパターンです。

形が合わなければ、`MatchError`になります。
たとえば、`{:ok, poll} = {:error, :not_found}`は失敗します。
「ここでは成功しているはずだ」という前提を、そのままコードに書けるわけです。前提が崩れたら、間違った値のまま先へ進まず、その場で止まります。

マップのパターンは、書いたキーだけを確かめます。
`%{}`は「空のマップ」ではなく「マップなら何でもよい」という意味です。空かどうかは、`poll == %{}`で比べます。

### いまの値と比べるには、ピン演算子を使う

パターンのなかに変数を書くと、いつでも新しく束縛されます。
すでに持っている値と比べたいときは、`^`（ピン演算子）を付けます。

<span class="listing-number">**サンプルコード3-5**　pin.exs</span>

```elixir
expected = "寿司"

# ^ がないと、expected は新しい値に束縛される
case "カレー" do
  expected -> IO.puts("^なし: #{expected}に合った")
end

# ^ を付けると、いまの値と比べる
case "カレー" do
  ^expected -> IO.puts("^あり: 寿司だった")
  other -> IO.puts("^あり: #{other}は寿司ではない")
end
```

実行結果：

```
^なし: カレーに合った
^あり: カレーは寿司ではない
```

`^`のない1つ目は、`"カレー"`が`expected`に束縛されただけで、何とでも合います。
変数との比較のつもりで書くと、エラーにならないまま、間違った結果になります。
「比べるなら`^`」と覚えてください。

実際には、`case`のなかよりも、データベースへの問い合わせや、特定の返事だけを待つ場面でよく使います。
第9章で、プロセスからの返事を取り違えないために、もう一度登場します。

## caseで形に応じて分ける

`case`は、値を上から順にパターンと比べ、最初に合ったところを実行します。

<span class="listing-number">**サンプルコード3-6**　case.exs</span>

```elixir
describe = fn message ->
  case message do
    {:vote, voter, option} -> "#{voter}が#{option}に投票"
    {:close, votes} when votes == 0 -> "票がないまま終了"
    {:close, votes} -> "#{votes}票で終了"
    _ -> "知らない知らせ"
  end
end

IO.puts(describe.({:vote, "花子", "寿司"}))
IO.puts(describe.({:close, 0}))
IO.puts(describe.({:close, 12}))
IO.puts(describe.(:hello))
```

実行結果：

```
花子が寿司に投票
票がないまま終了
12票で終了
知らない知らせ
```

種類で分けることと、中身を取り出すことが、同時に済みました。
`when`の後ろは**ガード**で、形だけでは表せない条件を足します。
`_`はどんな値にも合うので、最後に置きます。どこにも合わなければ、`CaseClauseError`で止まります。

同じ場合分けを、Javaでも書いてみます。

※ここではJavaで表現しますが、Kotlin、Swift、Rust、最近のPythonなどにも、似た書き方があります。

<span class="listing-number">**サンプルコード3-6**　Messages.java</span>

```java
sealed interface Message {}
record Vote(String voter, String option) implements Message {}
record Close(int votes) implements Message {}

String describe(Message message) {
    return switch (message) {
        case Vote(var voter, var option) ->
            voter + "が" + option + "に投票";
        case Close(var votes) when votes == 0 -> "票がないまま終了";
        case Close(var votes) -> votes + "票で終了";
    };
}

void main() {
    IO.println(describe(new Vote("花子", "寿司")));
    IO.println(describe(new Close(0)));
    IO.println(describe(new Close(12)));
}
```

実行結果：

```
花子が寿司に投票
票がないまま終了
12票で終了
```

形で分けて中身を取り出すところは、そっくりです。いまのJavaを書いている人なら、この考え方にはすぐ慣れます。

違いは2つあります。
1つ目は、準備の量です。Javaでは、先に型を宣言します。Elixirでは、タプルを書けば、すぐに分けられます。
手軽な反面、`{:close, votes}`という約束は、どこにも宣言されません。
2つ目は、使える場所です。Elixirでは、同じパターンを`=`、`case`、関数の引数、メッセージの受信のどこでも使えます。

Javaの`sealed`は、`Message`の種類がこの2つだけだと約束する印です。そのおかげで、場合分けが漏れるとコンパイルエラーになります。
Elixirでは、漏れをコンパイラーが必ず見つけてくれるわけではありません。`_`で受けて黙って進むより、合わずに止まるほうが、漏れに早く気づけます。

`case`も`if`も式なので、結果の値を返します。
分岐のなかで外側の変数を書き換えるのではなく、`label = if open?, do: "受付中", else: "終了"`のように、結果を受け取って使います。
中で束縛し直しても、外側には伝わりません。

## コンパイラーが見つける型の誤り

Elixirでは、変数や引数に型を書きません。
それでも、コンパイラーは値の流れから型を推論し、確実におかしい部分を警告します。

<span class="listing-number">**サンプルコード3-7**　type_warning.exs</span>

```elixir
defmodule Label do
  def status(poll) do
    case Map.fetch(poll, :status) do
      {:ok, status} -> "状態: #{status}"
      nil -> "状態なし"
    end
  end
end

IO.puts(Label.status(%{status: :open}))
```

実行結果：

```
状態: open
```

表示される警告：

```
    warning: the following clause will never match:

        nil ->

    because it attempts to match on the result of:

        Map.fetch(poll, :status)

    which has type:

        dynamic(:error or {:ok, term()})
```

プログラムは動きましたが、`nil ->`の行は決して選ばれない、と教えています。
`Map.fetch/2`は、キーがないと`nil`ではなく`:error`を返すからです。このままでは、`status`のないマップを渡したときに`CaseClauseError`になります。

警告は、次の順に読みます。

1. `will never match`: 何が問題か
2. `because`の後ろ: どの式の結果と比べているか
3. `which has type`の後ろ: その式が、実際に返しうる値

型の表示は、`:error`か`{:ok, 何か}`のどちらかだ、と読めます。
警告が出ないことは、誤りがないことを意味しません。何が見つかり、何が見つからないかは、第15章で扱います。

## QuickPollを育てる

投票のデータを、ここまでの道具だけで表してみます。

<span class="listing-number">**サンプルコード3-8**　votes.exs</span>

```elixir
poll = {"昼食", ["カレー", "寿司"]}
votes = [{"花子", "寿司"}, {"太郎", "カレー"}]

{title, [first, second]} = poll
IO.puts("#{title}: #{first}か#{second}")

# 新しい票を先頭に足した、別のリストを作る
new_votes = [{"次郎", "寿司"} | votes]
IO.inspect(new_votes, label: "新しい票")
IO.puts("元の票は#{length(votes)}件のまま")

[{voter, option} | _] = new_votes
IO.puts("最後に投票したのは#{voter}（#{option}）")
```

実行結果：

```
昼食: カレーか寿司
新しい票: [{"次郎", "寿司"}, {"花子", "寿司"}, {"太郎", "カレー"}]
元の票は2件のまま
最後に投票したのは次郎（寿司）
```

題名と選択肢の組はタプル、選択肢と票はリストで表しました。
票を足しても、元の`votes`は2件のままです。

小さいうちは、これで十分です。
ただ、`{"昼食", ["カレー", "寿司"]}`の1つ目が題名だという約束は、書いた人の頭のなかにしかありません。
第6章で、項目に名前を付けて表し直します。

## つまずきやすいところ

パターンマッチは、慣れるまで、合わない理由がわかりにくいものです。
思い違いの多い2つを、確かめておきましょう。

<span class="listing-number">**サンプルコード3-9**　same_name.exs</span>

```elixir
# 合わなかったときに、右側にあった値を表示する
try_match = fn label, fun ->
  try do
    fun.()
    IO.puts("#{label}: 合った")
  rescue
    e in MatchError -> IO.puts("#{label}: 合わない #{inspect(e.term)}")
  end
end

check = fn pair, poll ->
  # 同じ名前を2回書くと、「2つが同じ値」という条件になる
  try_match.("同じ名前", fn -> {name, name} = pair end)

  # マップのパターンに書いたキーは、必ずなければならない
  try_match.("ないキー", fn -> %{limit: _limit} = poll end)
  try_match.("あるキー", fn -> %{title: _title} = poll end)
end

check.({"花子", "太郎"}, %{title: "昼食"})
```

実行結果：

```
同じ名前: 合わない {"花子", "太郎"}
ないキー: 合わない %{title: "昼食"}
あるキー: 合った
```

`try`と`rescue`は、合わなかったことを表示するために使っています。くわしくは第7章で説明します。

1つ目の`{name, name}`は、「2つの値を取り出し、あとのほうで上書きする」という意味にはなりません。
同じ名前を2回書くと、「この2か所には、同じ値が入っているはずだ」という条件になります。`"花子"`と`"太郎"`は違う値なので、合いませんでした。

2つ目の`%{limit: _limit}`は、`limit`というキーのあるマップだけに合います。
キーがなければ`nil`が入る、と考えていると、ここで止まって驚きます。必ずあるとは限らないキーは、パターンで取り出さず、`Map.get/2`で読みます。

`MatchError`が出たときは、次のように考えてください。

1. エラーの説明文`no match of right hand side value:`の後ろに、**右側に実際にあった値**が書かれている
2. その値を、左側のパターンと、外側から順に見比べる
3. 右側が`{:error, ...}`なら、パターンではなく、その前の処理が失敗している

3つ目が、いちばん多い原因です。パターンを直すのではなく、なぜ失敗が返ってきたのかを調べます。

## 本章のまとめ

本章では、値は変わらないこと、`=`は形を合わせる操作であることを学びました。

- 変わるのは値ではなく、名前が指す先である
- パターンマッチは、形の確認と取り出しを同時に行う
- いまの値と比べるときは、`^`を付ける
- 偽になるのは、`false`と`nil`だけである

## 章末演習

本章の演習課題は、GitHubリポジトリに用意しています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/exercises/chapter03/`</span>。
実際に手を動かしてコードを確認しながら理解を深めてください。

### 次のステップ

パターンマッチを関数の引数に広げ、小さな関数をつないで処理を組み立てます。
基礎課題が完了したら、次の章に進みましょう。
