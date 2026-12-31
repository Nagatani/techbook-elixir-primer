# <b>5章</b> <span>コレクションと繰り返し</span><small>ループから再帰、そしてEnumへ</small>

## 本章の学習目標

- 再帰でリストを処理する関数を書ける
- `Enum`の主な関数を目的に応じて選べる
- `Stream`による遅延評価が役立つ場面を説明できる

## ループがないのに、どう繰り返すのか

Elixirには、`while`文も、カウンターを増やす`for`文もありません。
値が変わらないので、ループの外の変数を少しずつ書き換える方法が使えないからです。

まず、見慣れた形を確認しておきます。

※ここではJavaで表現しますが、`for`文のある言語なら、どれも似た形になります。

<span class="listing-number">**サンプルコード5-1**　Total.java</span>

```java
void main() {
    int[] votes = {12, 30, 7};
    int total = 0;

    for (int n : votes) {
        total = total + n;
    }
    IO.println("合計: " + total);
}
```

実行結果：

```
合計: 49
```

ループの外に`total`を用意し、1回ごとに書き換えています。
この習慣のまま、Elixirで合計を求めてみます。

<span class="listing-number">**サンプルコード5-1**　outer_variable.exs</span>

```elixir
votes = [12, 30, 7]
total = 0

# 中の total は、外側の total とは別の名前になる
Enum.each(votes, fn n -> total = total + n end)
IO.puts("Enum.each のあと: #{total}")

total = Enum.reduce(votes, 0, fn n, acc -> acc + n end)
IO.puts("Enum.reduce の結果: #{total}")
```

実行結果：

```
Enum.each のあと: 0
Enum.reduce の結果: 49
```

表示される警告：

```
    warning: variable "total" is unused (there is a variable with the same name in the context, use the pin operator (^) to match on it or prefix this variable with underscore if it is not meant to be used)
```

`Enum.each/2`に渡した関数のなかの`total`は、外側とは別の名前です。
何回繰り返しても、外側は`0`のままです。コンパイラーも、使われない変数だと警告しています。

結果は、`Enum.reduce/3`のように、戻り値として受け取ります。
`reduce`に渡す関数は、要素`n`と、それまでの結果`acc`を受け取り、次の結果を返します。
2番目の引数の`0`は、最初の`acc`です。

| 回 | 要素`n` | 受け取った`acc` | 関数が返す値 |
|---|---|---|---|
| 1 | `12` | `0` | `12` |
| 2 | `30` | `12` | `42` |
| 3 | `7` | `42` | `49` |

返した値が、1つ下の行の`acc`になります。最後の`49`が、`reduce`全体の戻り値です。

Javaのループで`total`が受け持っていた役目を、`acc`が引き継いでいるわけです。違いは、書き換えるのではなく、次の回へ手渡していくところです。
本章では、その土台になっている再帰から見ていきます。

## リストの構造と再帰

リストは、先頭の要素と、残りのリストの組でできています。残りがなくなれば、空のリスト`[]`です。
この形に合わせて、関数の節を2つ書きます。

<span class="listing-number">**サンプルコード5-2**　recursion.exs</span>

```elixir
defmodule MyList do
  # 空のリストの合計は0
  def sum([]), do: 0
  # 先頭と、残りの合計を足す
  def sum([first | rest]), do: first + sum(rest)

  # 途中の結果を、引数に持たせる書き方
  def sum_with_acc(list), do: do_sum(list, 0)

  defp do_sum([], acc), do: acc
  defp do_sum([first | rest], acc), do: do_sum(rest, acc + first)
end

IO.puts(MyList.sum([12, 30, 7]))
IO.puts(MyList.sum_with_acc([12, 30, 7]))
```

実行結果：

```
49
49
```

`sum([12, 30, 7])`は、次のように進みます。

```text
sum([12, 30, 7])
12 + sum([30, 7])
12 + (30 + sum([7]))
12 + (30 + (7 + sum([])))
12 + (30 + (7 + 0))
49
```

呼ぶたびに、リストが1つずつ短くなります。
空のリストに着くと`0`が返り、待っていた足し算が、内側から順に行われます。

「空なら終わり、そうでなければ先頭を処理して残りに進む」という形は、リストの再帰に共通です。
終わりの条件を先に書くと、止まらない再帰を防げます。

`sum_with_acc/1`は、途中の合計を引数`acc`に持たせました。

```text
do_sum([12, 30, 7], 0)
do_sum([30, 7], 12)
do_sum([7], 42)
do_sum([], 49)
49
```

こちらは、待っている足し算がありません。どの行を見ても、そこまでの合計が`acc`に入っています。
ループなら変数を書き換えるところを、新しい値で自分を呼び直しています。

### 呼び出しが深くなっても、あふれないのか

再帰と聞いて、スタックオーバーフローを心配した人もいるでしょう。
`do_sum/2`は、最後に自分を呼ぶだけで、戻ってからする仕事がありません。このような**末尾呼び出し**では、Erlang VMは呼び出し元の記録を積まずに次へ移ります。何億回でも、いつまでも続けられます。
第3部で作るサーバーは、この性質を使って動き続けます。

`sum/1`は末尾呼び出しではありませんが、Erlang VMのスタックは呼び出しが深くなるにつれて伸びるので、数百万件のリストでも普通に動きます。
まず読みやすいほうで書き、終わりのない繰り返しでは末尾呼び出しを使う、と考えれば十分です。

ループの書き換えの対応は、付録B「他言語との対応表」にもまとめています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/appendix/language-comparison/`</span>。

## Enumで目的を書く

毎回、再帰を書く必要はありません。よくある繰り返しは、`Enum`モジュールに用意されています。

<span class="listing-number">**サンプルコード5-3**　enum.exs</span>

```elixir
votes = [{"花子", "寿司"}, {"太郎", "カレー"}, {"次郎", "寿司"}]
options = Enum.map(votes, fn {_voter, option} -> option end)

IO.inspect(options, label: "map")
IO.inspect(Enum.filter(options, &(&1 == "寿司")), label: "filter")
IO.inspect(Enum.find(votes, &(elem(&1, 0) == "太郎")), label: "find")
IO.inspect(Enum.any?(options, &(&1 == "ピザ")), label: "any?")
IO.inspect(Enum.frequencies(options), label: "frequencies")

by_option = Enum.group_by(votes, &elem(&1, 1), &elem(&1, 0))
IO.inspect(by_option, label: "group_by")

IO.puts("番号を付ける")

for {option, n} <- Enum.with_index(["カレー", "寿司"], 1) do
  IO.puts("  #{n}. #{option}")
end
```

実行結果：

```
map: ["寿司", "カレー", "寿司"]
filter: ["寿司", "寿司"]
find: {"太郎", "カレー"}
any?: false
frequencies: %{"カレー" => 1, "寿司" => 2}
group_by: %{"カレー" => ["太郎"], "寿司" => ["花子", "次郎"]}
番号を付ける
  1. カレー
  2. 寿司
```

手続き型のループで何をしていたかによって、次のように選びます。

| ループでしていたこと | 使う関数 |
|---|---|
| 要素を1つずつ変換する | `map/2` |
| 条件に合うものだけを残す | `filter/2`、`reject/2` |
| 見つかったら`break`する | `find/2`、`any?/2`、`take_while/2` |
| 個数を数える | `count/2`、`frequencies/1` |
| 種類ごとに分ける | `group_by/3` |
| 番号も使う | `with_index/2` |
| 1つの値にまとめる | `sum/1`、`reduce/3` |

`reduce/3`があれば何でも書けますが、最初に選ぶ関数ではありません。
目的に合う名前の関数を使えば、読む人は中身を追わずに済みます。
`for`文は、本体を読むまで、変換と絞り込みと集計のどれなのかがわかりません。`filter`と書いてあれば、結果が元より増えないことまで、名前だけでわかります。
まず`Enum`から探し、なければ`reduce/3`、それでも合わなければ再帰を書く、という順番を勧めます。

JavaのStream APIと似ていますが、`Enum`の関数は、呼ぶたびに処理を終えて結果のリストを返します。
必要になるまで処理を遅らせるのは、あとで扱う`Stream`です。

### 最後に足すと、遅くなる

リストを組み立てるときは、足す位置に気をつけます。

<span class="listing-number">**サンプルコード5-4**　append.exs</span>

```elixir
measure = fn label, fun ->
  {time, _result} = :timer.tc(fun)
  IO.puts("#{label}: #{Float.round(time / 1000, 1)}ミリ秒")
end

numbers = Enum.to_list(1..20_000)

measure.("最後に足す", fn ->
  Enum.reduce(numbers, [], fn n, acc -> acc ++ [n] end)
end)

measure.("先頭に足して、最後に逆順", fn ->
  numbers
  |> Enum.reduce([], fn n, acc -> [n | acc] end)
  |> Enum.reverse()
end)
```

実行結果：

```
最後に足す: 732.4ミリ秒
先頭に足して、最後に逆順: 0.2ミリ秒
```

2万件で、これだけの差が付きました。
配列に慣れていると、末尾に足すのは安い操作だと感じます。Elixirのリストでは逆です。

`++`は、2つのリストをつなげる演算子です。
`acc ++ [n]`は、足すたびに左側のリストを全部コピーします。件数が2倍になると、時間は約4倍になります。
先頭に足していき、最後に1回だけ`Enum.reverse/1`で逆順にするのが定石です。

同じ理由で、番号を指定して読む`Enum.at/2`を繰り返すのも避けます。
番号で何度も読むなら、第6章のマップが向いています。

## 内包表記forの使いどころ

Elixirの`for`は、文ではなく、新しいコレクションを作る式です。

<span class="listing-number">**サンプルコード5-5**　comprehension.exs</span>

```elixir
# 2つのリストの組み合わせから、条件に合うものだけを残す
pairs =
  for day <- ["土", "日"],
      time <- [11, 12, 13],
      time != 12,
      do: {day, time}

IO.inspect(pairs)

# into: で、マップとして受け取る
lengths =
  for option <- ["カレー", "寿司"],
      into: %{},
      do: {option, String.length(option)}

IO.inspect(lengths)

# パターンに合わない要素は、読み飛ばされる
results = [{:ok, 3}, {:error, :closed}, {:ok, 5}]
IO.inspect(for {:ok, votes} <- results, do: votes)
```

実行結果：

```
[{"土", 11}, {"土", 13}, {"日", 11}, {"日", 13}]
%{"カレー" => 3, "寿司" => 2}
[3, 5]
```

1つ目は、組み合わせと絞り込みです。`Enum`で書くと、関数の入れ子になります。
2つ目の`into:`は、結果をリスト以外の形で受け取ります。
3つ目のように、`<-`の左のパターンに合わない要素は、エラーにならずに読み飛ばされます。絞り込みには便利ですが、合わないものに気づけないことも意味します。

1つのリストを変換するだけなら、`Enum.map/2`で十分です。
組み合わせを作る、取り出しと絞り込みを同時にする、マップを組み立てる、という場面で`for`を選びましょう。

## Streamで必要な分だけ処理する

大きなファイルを、`Enum`と`Stream`で処理して比べます。
プロセスごとにメモリが分かれている性質を利用して、それぞれが使った量を測りました。

<span class="listing-number">**サンプルコード5-6**　stream.exs</span>

```elixir
path = Path.join(System.tmp_dir!(), "votes_#{System.pid()}.log")

lines =
  for n <- 1..200_000, do: "user#{n},#{Enum.random(["カレー", "寿司"])}\n"

File.write!(path, lines)

defmodule Memory do
  # 新しいプロセスで実行し、終わったときのメモリを返す
  def measure(fun) do
    Task.async(fn ->
      count = fun.()
      {:memory, bytes} = Process.info(self(), :memory)
      {count, div(bytes, 1024)}
    end)
    |> Task.await(:infinity)
  end
end

sushi? = &String.ends_with?(&1, "寿司")

{all, kb} =
  Memory.measure(fn ->
    path |> File.read!() |> String.split("\n") |> Enum.count(sushi?)
  end)

IO.puts("全部を読んでから数える: #{kb}KB")

{one_by_one, kb} =
  Memory.measure(fn ->
    path
    |> File.stream!()
    |> Stream.map(&String.trim/1)
    |> Enum.count(sushi?)
  end)

IO.puts("1行ずつ読みながら数える: #{kb}KB")
IO.inspect(all == one_by_one, label: "同じ結果")
File.rm!(path)
```

実行結果：

```
全部を読んでから数える: 17465KB
1行ずつ読みながら数える: 19KB
同じ結果: true
```

`File.read!/1`は、ファイルの全体をメモリに載せます。
`File.stream!/1`と`Stream.map/2`は、呼んだだけでは何も読みません。最後の`Enum.count/2`が1行ほしいと言うたびに、1行だけ読んで変換します。

表示された量には、1つ注意があります。長い文字列の本体はプロセスの外に置かれるので、読み込んだファイルそのものの大きさは含まれていません。
実際の差は、この数字よりさらに開きます。

`Stream`は、「こう処理する」という手順だけを組み立てて、結果を求められるまで待ちます。
JavaのStream APIが、`toList()`などを呼ぶまで動かないのと同じ考え方です。

ただし、`Stream`は速くするための道具ではありません。1件ごとの手間は、むしろ増えます。
次のどれにも当てはまらなければ、`Enum`を使いましょう。

- メモリに載せたくないほど大きいデータを扱う
- 途中で打ち切るので、残りを処理したくない
- 終わりのないデータを扱う

## QuickPollを育てる

票のリストから、選択肢ごとの得票数を集計します。

<span class="listing-number">**サンプルコード5-7**　tally.exs</span>

```elixir
defmodule Tally do
  # 0票の選択肢も含めて、票の多い順に並べる
  def results(votes, options) do
    counts =
      Enum.frequencies_by(votes, fn {_voter, option} -> option end)

    options
    |> Enum.map(&{&1, Map.get(counts, &1, 0)})
    |> Enum.sort_by(fn {_option, count} -> count end, :desc)
  end
end

votes = [{"花子", "寿司"}, {"太郎", "カレー"}, {"次郎", "寿司"}]

for {option, count} <- Tally.results(votes, ["カレー", "寿司", "そば"]) do
  IO.puts("#{option}: #{count}票")
end
```

実行結果：

```
寿司: 2票
カレー: 1票
そば: 0票
```

`Enum.frequencies_by/2`だけでは、票が入っていない「そば」が結果に出てきません。
そこで、選択肢のほうを基準にして、票がなければ`0`を使います。
`Map.get/3`は、キーがないときに3つ目の引数を返す関数です。

手続き型で書くと、どうなるでしょうか。

※ここではJavaで表現しますが、`HashMap`を辞書や連想配列に読み替えれば、ほかの言語でも同じです。

<span class="listing-number">**サンプルコード5-7**　Tally.java</span>

```java
void main() {
    var options = List.of("カレー", "寿司", "そば");
    var votes = List.of("寿司", "カレー", "寿司");

    // 0票で初期化してから、1票ずつ数える
    var counts = new HashMap<String, Integer>();
    for (var option : options) counts.put(option, 0);
    for (var vote : votes) counts.put(vote, counts.get(vote) + 1);

    var sorted = new ArrayList<>(options);
    sorted.sort((a, b) -> counts.get(b) - counts.get(a));
    for (var option : sorted) {
        IO.println(option + ": " + counts.get(option) + "票");
    }
}
```

実行結果：

```
寿司: 2票
カレー: 1票
そば: 0票
```

こちらは、表を用意し、1票ごとに中身を書き換え、最後に並べ替えています。どう数えるかの手順が、そのまま書かれています。
Elixirのほうは、票を数え、組にして並べ替えるという、変換の並びです。
どちらも正しく動きます。Elixirで書くときは、「何を書き換えるか」ではなく、「次に何へ変換するか」と考えると、手が動きやすくなります。

`Tally.results/2`も純粋な関数です。票が3件でも3万件でも、書き方は変わりません。

## つまずきやすいところ

`Enum.reduce/3`は、`Enum`のなかで、最初に戸惑いやすい関数です。
章のはじめでは表で追いました。今度は、途中の値を自分で表示して確かめます。

<span class="listing-number">**サンプルコード5-8**　reduce_steps.exs</span>

```elixir
votes = [12, 30, 7]

total =
  Enum.reduce(votes, 0, fn n, acc ->
    next = acc + n
    IO.puts("n=#{n}、acc=#{acc} → 次のacc=#{next}")
    # 最後の式の値が、次の回の acc になる
    next
  end)

IO.puts("結果: #{total}")

# 条件に合わない回に何を返すかを、忘れやすい
forgot = fn n, acc -> if n >= 10, do: acc + n end
IO.inspect(Enum.reduce(votes, 0, forgot), label: "elseなし")

kept = fn n, acc -> if n >= 10, do: acc + n, else: acc end
IO.inspect(Enum.reduce(votes, 0, kept), label: "elseあり")
```

実行結果：

```
n=12、acc=0 → 次のacc=12
n=30、acc=12 → 次のacc=42
n=7、acc=42 → 次のacc=49
結果: 49
elseなし: nil
elseあり: 42
```

Javaの`for`文と、次のように対応しています。

| `for`文 | `Enum.reduce/3` |
|---|---|
| `int total = 0;` | 2番目の引数`0` |
| ループのなかの`total` | 関数の引数`acc` |
| `total = total + n;` | 関数の最後の式の値 |
| ループを抜けたあとの`total` | `reduce`の戻り値 |

見落としやすいのは、3行目です。
関数の最後の式の値が、そのまま次の回の`acc`になります。**何を返すか**が、書き換える代わりになっているわけです。

「elseなし」の例では、`7`のときに条件が合わず、`if`が`nil`を返しました。
足し算をしなかっただけのつもりが、それまでの合計まで`nil`に置き換わっています。
もし`nil`のあとにもう1つ大きい数があれば、`nil + n`になり、`ArithmeticError`で止まります。
条件に合わない回でも、「それまでの値をそのまま返す」と書かなければなりません。

`reduce`の動きがわからなくなったら、この例のように、`IO.puts/1`を挟んで`acc`の移り変わりを見てください。
表示の行は、最後の式にしないように注意します。`IO.puts/1`が返すのは`:ok`なので、それが次の`acc`になってしまいます。

## 本章のまとめ

本章では、再帰でリストをたどるしくみと、`Enum`・`for`・`Stream`の使い分けを学びました。

- 繰り返しの結果は、外の変数ではなく戻り値で受け取る
- まず`Enum`から、目的に合う名前の関数を探す
- リストには先頭から足し、必要なら最後に逆順にする
- `Stream`は、大きいデータや途中で打ち切る処理に使う

## 章末演習

本章の演習課題は、GitHubリポジトリに用意しています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/exercises/chapter05/`</span>。
実際に手を動かしてコードを確認しながら理解を深めてください。

### 次のステップ

マップと構造体を使い、アプリケーションのデータをモデル化します。
基礎課題が完了したら、次の章に進みましょう。
