# <b>4章</b> <span>関数とパイプライン</span><small>メソッドではなく変換をつなぐ</small>

## 本章の学習目標

- 複数の節とガードを持つ関数を書ける
- 無名関数とキャプチャ演算子を使える
- パイプ演算子で処理の流れを表現できる

## メソッドがないと、処理はどこに書くのか

オブジェクト指向では、データとそれを扱うメソッドを、同じクラスに入れます。
Elixirの値は、メソッドを持ちません。`"寿司".length()`ではなく、`String.length("寿司")`と書きます。

処理は関数に書き、関数はモジュールにまとめます。
データは、いつも引数として渡します。何を受け取って何を返すかが、呼び出しの場所を見ればわかります。

オブジェクトのメソッドは、引数のほかに、オブジェクトが持つフィールドも読み書きします。
結果を知るには、それまでにどのメソッドが呼ばれたかも考えなければなりません。
Elixirの関数では、頼りになるのは引数だけです。その分、1つひとつを切り離して理解できます。
本章では、小さな関数を作り、つないで、処理を組み立てます。

## モジュールと名前付き関数

モジュールは`defmodule`、関数は`def`で定義します。

<span class="listing-number">**サンプルコード4-1**　label.exs</span>

```elixir
defmodule Label do
  # 引数が1つの show/1 と、2つの show/2 は、別の関数
  def show(count), do: show(count, "票")
  def show(count, unit), do: "#{format(count)}#{unit}"

  # defp は、このモジュールの中からだけ呼べる
  defp format(count) when count >= 1000 do
    "#{div(count, 1000)}千"
  end

  defp format(count), do: "#{count}"
end

IO.puts(Label.show(12))
IO.puts(Label.show(3000))
IO.puts(Label.show(8, "人"))
```

実行結果：

```
12票
3千票
8人
```

`return`はありません。最後に計算した式が、戻り値になります。
短い関数は、`def show(count), do: ...`のように1行で書けます。`do ... end`と書いても、意味は変わりません。

`show/1`は、単位を補って`show/2`を呼んでいるだけです。
こうした引数の省略には、`def show(count, unit \\ "票")`という書き方もあります。第6章で使います。

`show/1`と`show/2`は、名前が同じでも引数の数が違うので、別の関数です。
引数の数のことを**アリティ**と呼びます。エラーの表示や文書でも、`show/2`のように、いつもアリティまで書かれます。

`defp`で定義した関数は、モジュールの外から呼べません。
公開する関数を`def`で少なく保ち、手順の細部は`defp`に置きます。

関数の名前の最後には、`?`や`!`を付けられます。
`?`は真偽値を返す関数、`!`は失敗したときに例外を投げる関数、という約束です。

メソッドや高階関数との対応は、付録B「他言語との対応表」にもまとめています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/appendix/language-comparison/`</span>。

## 引数のパターンで分ける

前の例の`format/1`は、`def`の行を2つ書いて場合分けをしていました。
この1つひとつを関数の**節**と呼びます。引数の部分には、第3章のパターンとガードをそのまま書けます。

<span class="listing-number">**サンプルコード4-2**　clauses.exs</span>

```elixir
defmodule Discount do
  # 引数の形とガードで、選ばれる節が決まる
  def price(amount, {:rate, percent}) when percent in 0..100 do
    amount - div(amount * percent, 100)
  end

  def price(amount, {:off, yen}) when yen >= amount, do: 0
  def price(amount, {:off, yen}), do: amount - yen
  def price(amount, :none), do: amount
end

IO.puts(Discount.price(1000, {:rate, 20}))
IO.puts(Discount.price(1000, {:off, 300}))
IO.puts(Discount.price(1000, {:off, 5000}))
IO.puts(Discount.price(1000, :none))
```

実行結果：

```
800
700
0
1000
```

割引の種類ごとに、節が分かれています。
`0..100`は、0から100までの範囲です。`percent in 0..100`は、`percent`がそのなかに入っているかを確かめます。
手続き型の言語なら、先頭に`if`を並べて、条件に合えば早めに`return`するところです。

※ここではJavaで表現しますが、`if`と`return`のある言語なら、ほとんど同じ形になります。

<span class="listing-number">**サンプルコード4-2**　Discount.java</span>

```java
int price(int amount, String type, int value) {
    if (type.equals("none")) {
        return amount;
    }
    if (type.equals("rate")) {
        if (value < 0 || value > 100) {
            throw new IllegalArgumentException("割引率: " + value);
        }
        return amount - amount * value / 100;
    }
    if (type.equals("off")) {
        return Math.max(amount - value, 0);
    }
    throw new IllegalArgumentException("種類: " + type);
}

void main() {
    IO.println(price(1000, "rate", 20));
    IO.println(price(1000, "off", 300));
    IO.println(price(1000, "off", 5000));
    IO.println(price(1000, "none", 0));
}
```

実行結果：

```
800
700
0
1000
```

計算の中身は同じです。違うのは、条件の置き場所です。
Javaでは、関数のなかに入ってから、上から順に条件を確かめます。
Elixirでは、条件が関数の入り口にあります。節の1行目を読めば、どんな引数のときの計算なのかがわかります。

引数の形にも注目してください。Javaのほうは、割引のないときにも`value`を渡さなければならず、使わない`0`を書いています。
Elixirでは、割引率は`{:rate, 20}`、割引なしは`:none`と、必要な値だけを持たせました。
もちろん、Javaでも第3章のようにレコードで種類を分ければ、同じように書けます。

Elixirでは、「この形の引数なら、こう計算する」という式を並べます。`return`がなくて困る場面の多くは、節に分けると片付きます。

どの節にも合わない引数で呼ぶと、`FunctionClauseError`になります。
たとえば、`Discount.price(1000, {:rate, 150})`は、0〜100の範囲を外れるので失敗します。おかしな割引率で計算が進むことはありません。
Javaの例にあった、範囲を確かめて例外を投げる処理を、ガードが兼ねています。

### 節は、狭い条件から順に書く

節は、上から順に試されます。次の例は、500票なのに「人気」になりません。

<span class="listing-number">**サンプルコード4-3**　clause_order.exs</span>

```elixir
defmodule Order do
  # 広い条件を先に書いてしまった例
  def rank(votes) when votes >= 0, do: "参加中"
  def rank(votes) when votes >= 100, do: "人気"
end

IO.puts(Order.rank(500))
```

実行結果：

```
参加中
```

`votes >= 0`が先にあるので、2つ目の節には届きません。
条件の狭い節を上に、広い節を下に置きます。

コンパイラーは、この誤りを警告しませんでした。
型のうえで決して選ばれない節は見つけますが、数の大小の重なりまでは調べないためです。
Javaでは、シールインターフェイスを使えば、`switch`の漏れをコンパイルエラーにできます。Elixirに同じ保証はないので、節の順番と漏れは、テストで確かめます。

## 関数を値として渡す

Elixirでは、関数も、数や文字列と同じ値です。変数に入れたり、引数として渡したりできます。

まず、いちばん小さな形で試します。得票数に「票」を付ける関数です。

<span class="listing-number">**サンプルコード4-4**　small_functions.exs</span>

```elixir
# 数を受け取り、文字列を返す関数を、変数に入れる
label = fn votes -> "#{votes}票" end

# 自分で呼ぶ
IO.inspect(label.(12))

# Enum.map に渡し、要素の数だけ呼んでもらう
IO.inspect(Enum.map([12, 30, 7], label))

# 同じ関数を、& で短く書く
IO.inspect(Enum.map([12, 30, 7], &"#{&1}票"))
```

実行結果：

```
"12票"
["12票", "30票", "7票"]
["12票", "30票", "7票"]
```

`fn 引数 -> 式 end`が、名前のない関数（無名関数）です。Javaのラムダ式`votes -> votes + "票"`と、役割は同じです。
`fn`の行を実行した時点では、まだ何も計算されません。計算のしかたが、`label`に入っただけです。

`Enum.map/2`は、受け取った関数を、要素の数だけ呼びます。

| 何回目か | `votes`に入る値 | 関数が返す値 |
|---|---|---|
| 1 | `12` | `"12票"` |
| 2 | `30` | `"30票"` |
| 3 | `7` | `"7票"` |

`label`を渡すときには、点もかっこも付けていません。呼んだ結果ではなく、関数そのものを渡すからです。
いつ、何回呼ぶかは、受け取った`Enum.map/2`が決めます。

### `&`は、`fn`を短くしたもの

`&`の書き方は、初めて見ると暗号のようです。`fn`から順に縮めると、同じものだとわかります。

| 段階 | 書き方 |
|---|---|
| `fn`で書く | `fn votes -> "#{votes}票" end` |
| 引数の名前をやめ、1つ目の引数を`&1`と書く | `"#{&1}票"` |
| 関数であることを示す`&`を、先頭に付ける | `&"#{&1}票"` |

読むときは、反対にたどります。先頭の`&`を見たら「ここから関数」、`&1`を見たら「1つ目の引数」と読み替えてください。

`&`には、もう1つ使い方があります。`&String.length/1`は、すでにある関数`String.length/1`を、値として取り出す書き方です。
計算はしないので、`&1`は出てきません。Javaのメソッド参照`String::length`にあたります。

短くて意味が明らかなときは`&`、引数に名前を付けて説明したいときは`fn`を使うと、読みやすくなります。
迷ったら`fn`で書いてください。動きは変わりません。

### 点を忘れると、別の関数を探しにいく

`label.(12)`の点を消して、`label(12)`にすると、どうなるでしょうか。
`label`は、すぐ上の行で作ったばかりです。結果を予想してから、続きを読んでください。

```
error: undefined function label/1 (there is no such import)
```

「`label/1`という関数はない」と言われ、1行も実行されませんでした。かっこのなかの補足は、いまは読み飛ばして構いません。
Elixirでは、変数の名前と、`def`で定義した関数の名前は、別々に管理されています。`label(12)`は、`def label(...)`で定義した関数を探す書き方なのです。
変数に入れた関数を呼ぶときだけ、点を付けます。面倒に見えますが、点があれば、呼んでいるのが変数の中身だと、読む人にもわかります。

### 並べ替えの基準を渡す

関数を渡せると、処理の一部だけを、あとから差し替えられます。
並べ替えの基準を、呼び出す側から渡してみます。

<span class="listing-number">**サンプルコード4-4**　functions_as_values.exs</span>

```elixir
defmodule Ranking do
  # 並べ方を、関数として受け取る
  def sort(results, key), do: Enum.sort_by(results, key)
end

results = [{"寿司", 12}, {"カレー", 30}, {"ラーメン", 7}]

by_votes = fn {_option, votes} -> votes end
IO.inspect(Ranking.sort(results, by_votes), label: "票の少ない順")

# 同じ基準を、& で書く
IO.inspect(Ranking.sort(results, &elem(&1, 1)), label: "同じ意味")
IO.inspect(Ranking.sort(results, &(-elem(&1, 1))), label: "多い順")

# 名前の付いた関数を渡すときは、引数の数も書く
IO.inspect(Enum.map(["寿司", "カレー"], &String.length/1), label: "文字数")

# 変数に入れた関数は、点を付けて呼ぶ
IO.puts(by_votes.({"そば", 5}))
```

実行結果：

```
票の少ない順: [{"ラーメン", 7}, {"寿司", 12}, {"カレー", 30}]
同じ意味: [{"ラーメン", 7}, {"寿司", 12}, {"カレー", 30}]
多い順: [{"カレー", 30}, {"寿司", 12}, {"ラーメン", 7}]
文字数: [2, 3]
5
```

並べ替えの関数は、基準を知りません。票の数で比べるのか、名前で比べるのかは、渡された関数が決めます。
Javaのラムダ式やメソッド参照を使ったことがあれば、考え方は同じです。

`&elem(&1, 1)`は、`fn result -> elem(result, 1) end`の短い書き方です。`{"寿司", 12}`のような組から、2つ目の値を取り出します。
`elem/2`は、位置を0から数えるので、`1`が2つ目になります。

差し替えたい処理が1つだけなら、関数を渡せば足ります。
オブジェクト指向のストラテジーパターンのように、インターフェイスと、それを実装するクラスを用意する必要はありません。
差し替える処理がいくつもまとまっているときの方法は、第8章で扱います。

## パイプ演算子で流れを書く

**パイプ演算子**`|>`は、左の値を、右の関数の第1引数に入れます。
`"寿司" |> String.length()`は、`String.length("寿司")`と同じ意味です。

1つだけなら、うれしさはわかりません。効果が出るのは、処理が続くときです。
利用者が入力した文字列から、投票の選択肢を取り出す処理を、2通りに書きました。

<span class="listing-number">**サンプルコード4-5**　pipeline.exs</span>

```elixir
text = "  寿司, カレー ,寿司,, ラーメン "

nested =
  Enum.uniq(
    Enum.reject(
      Enum.map(String.split(text, ","), &String.trim/1),
      &(&1 == "")
    )
  )

piped =
  text
  |> String.split(",")
  |> Enum.map(&String.trim/1)
  |> Enum.reject(&(&1 == ""))
  |> Enum.uniq()

IO.inspect(piped)
IO.inspect(nested == piped, label: "同じ結果")
```

実行結果：

```
["寿司", "カレー", "ラーメン"]
同じ結果: true
```

入れ子にした書き方は、内側から外側へ、実行の順とは逆に読まなければなりません。
`|>`を使うと、処理の流れが上から順に読めます。文字列を区切り、空白を除いてから、空の項目と重複を捨てています。

### 途中の値を追う

`|>`のあいだを、どんな値が流れているのでしょうか。
`IO.inspect/2`は、値を表示して、同じ値をそのまま返します。流れを壊さないので、パイプの途中に挟んで中を見られます。

<span class="listing-number">**サンプルコード4-5**　trace.exs</span>

```elixir
"  寿司, カレー ,寿司,, ラーメン "
|> String.split(",")
|> IO.inspect(label: "1. 区切る")
|> Enum.map(&String.trim/1)
|> IO.inspect(label: "2. 空白を除く")
|> Enum.reject(&(&1 == ""))
|> IO.inspect(label: "3. 空の項目を捨てる")
|> Enum.uniq()
|> IO.inspect(label: "4. 重複を捨てる")
```

実行結果：

```
1. 区切る: ["  寿司", " カレー ", "寿司", "", " ラーメン "]
2. 空白を除く: ["寿司", "カレー", "寿司", "", "ラーメン"]
3. 空の項目を捨てる: ["寿司", "カレー", "寿司", "ラーメン"]
4. 重複を捨てる: ["寿司", "カレー", "ラーメン"]
```

1行目で、文字列が、文字列のリストに変わりました。ここから先は、ずっとリストです。
2行目の`Enum.map(&String.trim/1)`は、引数が1つ足りないように見えます。省かれているのは第1引数で、そこに1行目のリストが入ります。

長いパイプを読むときは、各段で値の形がどう変わるかを追ってください。
思った結果にならないときも、同じように`IO.inspect/2`を挟めば、どの段でおかしくなったかがわかります。最後に`|> dbg()`を付けると、各段の値をまとめて表示できます。

### 順番を入れ替えて、壊してみる

空白を先に除きたくなって、1段目と2段目を入れ替えたとします。どの段で、何が起こるでしょうか。

```elixir
text = "寿司, カレー"

text
|> Enum.map(&String.trim/1)
|> String.split(",")
|> IO.inspect()
```

予想できたら、エラーの表示を見てください。

```
** (Protocol.UndefinedError) protocol Enumerable not implemented for BitString

Got value:

    "寿司, カレー"
```

`Enum.map/2`のところで止まりました。
`Got value`（受け取った値）を見ると、来たのは、まだ区切られていない文字列です。`Enum`の関数がほしかったのは、リストのように要素を順に取り出せる値でした。
`Enumerable`は「順に取り出せるもの」、`BitString`は、ここでは文字列を指します。

エラーの原因は、`Enum.map/2`の使い方ではなく、段の順番でした。
このように、来た値と、その段がほしかった形を並べると、直す場所が見えてきます。

### メソッドをつなげる書き方と比べる

オブジェクト指向の言語でメソッドをつなげる書き方に、よく似ています。

※ここではJavaで表現しますが、C#のLINQや、JavaScriptの配列のメソッドでも、同じように書けます。

<span class="listing-number">**サンプルコード4-5**　Pipeline.java</span>

```java
void main() {
    String text = "  寿司, カレー ,寿司,, ラーメン ";

    List<String> options = Arrays.stream(text.split(","))
            .map(String::trim)
            .filter(s -> !s.isEmpty())
            .distinct()
            .toList();

    IO.println(options);
}
```

実行結果：

```
[寿司, カレー, ラーメン]
```

読みやすさは、ほとんど変わりません。違うのは、つなげられるものの範囲です。
Javaでつなげられるのは、`Stream`が持つメソッドだけです。自分で書いた処理を途中に加えるには、`map`などに渡す形にします。
Elixirの`|>`は、どんな関数にも使えます。自分のモジュールの関数も、標準ライブラリの関数も、同じ流れに並べられます。値の種類が途中で変わっても構いません。

この書き方が自然に決まるように、Elixirの関数は、主役のデータを第1引数に取ります。
自分で関数を書くときも、この約束に合わせると、標準ライブラリの関数とつながります。

何でもパイプにする必要はありません。次の場面では、使わないほうが読みやすくなります。

- 関数を1つだけ呼ぶ。`String.trim(text)`で十分である
- 途中の結果に、名前を付けて説明したい
- 失敗しうる関数をつなぐ。`{:ok, 値}`が返る場合は、第7章の`with`が向いている

## QuickPollを育てる

票を加える処理と、数える処理を、関数にします。

<span class="listing-number">**サンプルコード4-6**　votes.exs</span>

```elixir
defmodule Votes do
  # 投票先が選択肢になければ、元の票をそのまま返す
  def add(votes, options, {_voter, option} = vote) do
    if option in options, do: [vote | votes], else: votes
  end

  def count(votes, option) do
    votes
    |> Enum.filter(fn {_voter, voted} -> voted == option end)
    |> length()
  end
end

options = ["カレー", "寿司"]

votes =
  []
  |> Votes.add(options, {"花子", "寿司"})
  |> Votes.add(options, {"太郎", "寿司"})
  |> Votes.add(options, {"次郎", "ピザ"})

IO.puts("寿司: #{Votes.count(votes, "寿司")}票")
IO.puts("カレー: #{Votes.count(votes, "カレー")}票")
IO.puts("受け付けた票: #{length(votes)}件")
```

実行結果：

```
寿司: 2票
カレー: 0票
受け付けた票: 2件
```

`Votes.add/3`は、票のリストを受け取り、新しいリストを返します。
何かを書き換えることも、画面に表示することもありません。
同じ引数で呼べば、いつでも同じ結果になります。このような関数を**純粋な関数**と呼びます。

純粋な関数は、準備も後片付けもなしに試せます。
テストのために、データベースを用意したり、時計を止めたりする必要もありません。
QuickPollの決まりは、最後までこの形で書きます。プロセスやデータベースが登場しても、ここは変わりません。

ピザへの票は、受け付けませんでした。けれども、呼び出した側には、断られたことが伝わりません。
この問題は、第7章で直します。

## つまずきやすいところ

Elixirのコードには、省略できる記号がたくさんあります。
書くときは楽ですが、慣れないうちは、何が関数で、何が引数なのかがわかりにくくなります。
迷ったときに省略を戻せるように、対応を確かめておきましょう。

<span class="listing-number">**サンプルコード4-7**　shorthand.exs</span>

```elixir
votes = 12

# 省略した形と、省略せずに書いた形
short = if votes > 10, do: "人気", else: "参加中"
long = if(votes > 10, [{:do, "人気"}, {:else, "参加中"}])
IO.inspect(short == long, label: "if")

short = String.split("カレー,,寿司", ",", trim: true)
long = String.split("カレー,,寿司", ",", [{:trim, true}])
IO.inspect(short == long, label: "最後の引数")

short = Enum.map([" カレー", "寿司 "], &String.trim/1)
long = Enum.map([" カレー", "寿司 "], fn s -> String.trim(s) end)
IO.inspect(short == long, label: "&")

short = %{title: "昼食"}
long = %{:title => "昼食"}
IO.inspect(short == long, label: "マップのキー")
```

実行結果：

```
if: true
最後の引数: true
&: true
マップのキー: true
```

4つとも、短い形と長い形で、まったく同じ結果になりました。

| 見かけた形 | 省略を戻した形 |
|---|---|
| `IO.puts "寿司"` | `IO.puts("寿司")` |
| `f(x, trim: true)` | `f(x, [{:trim, true}])` |
| `if x, do: a, else: b` | `if(x, [{:do, a}, {:else, b}])` |
| `%{title: "昼食"}` | `%{:title => "昼食"}` |
| `&String.trim/1` | `fn s -> String.trim(s) end` |
| `x \|> f(y)` | `f(x, y)` |

`if`は、特別な文に見えて、引数を2つ取る呼び出しです。
`,`を書き忘れて`if x do: a`とすると、`undefined function if/1`（引数が1つの`if`はない）というエラーになります。`do:`が2番目の引数の始まりだとわかれば、この表示にも納得できます。

自分で書くときは、呼び出しのかっこを省略しないことを勧めます。`mix format`も、ほとんどの場所で補ってくれます。
式が入れ子になって読みにくいときは、途中の値に名前を付けて、1行ずつに分けてください。短く書けることより、どこで何が起きているかを追えることのほうが大切です。

### ガードは、型まで確かめてくれない

もう1つ、引っかかりやすい点があります。
`def show(votes) when votes >= 0`という節に、数ではなく文字列の`"3"`を渡すと、どうなるでしょうか。
合わずに止まりそうですが、実際には合ってしまいます。
Elixirでは、種類の違う値どうしも大小を比べられ、文字列はどの数よりも大きいと決まっているからです。

数だけを受け取りたいときは、`when is_integer(votes) and votes >= 0`のように、種類も条件に加えます。

## 本章のまとめ

本章では、関数の節、値としての関数、パイプ演算子で変換を組み立てる方法を学びました。

- 関数は、名前とアリティで区別する
- 関数を渡すときは、呼ばずに渡す。変数に入れた関数は、点を付けて呼ぶ
- 場合分けは、節の並びで表す。狭い条件を上に置く
- 差し替えたい処理が1つなら、関数を渡す
- 主役のデータを第1引数に置き、`|>`でつなぐ。迷ったら、途中の値の形を追う
- 省略された記法に迷ったら、かっこと引数を補って読む

## 章末演習

本章の演習課題は、GitHubリポジトリに用意しています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/exercises/chapter04/`</span>。
実際に手を動かしてコードを確認しながら理解を深めてください。

### 次のステップ

`for`文も`while`文もない世界で、繰り返しをどう書くかを学びます。
基礎課題が完了したら、次の章に進みましょう。
