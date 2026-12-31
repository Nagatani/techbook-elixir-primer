# <b>7章</b> <span>失敗の扱い方</span><small>例外に頼らないエラー処理</small>

## 本章の学習目標

- `{:ok, 値}`と`{:error, 理由}`の約束に沿って関数を設計できる
- `with`で成功の流れを読みやすく書ける
- 戻り値で返す失敗と、プロセスを終わらせる失敗を区別できる

## 例外を捕まえずに、どう失敗を扱うのか

失敗には、2つの種類があります。

- 起こると予想できて、利用者や呼び出し側が対応できるもの。入力の誤り、締め切り後の投票など
- 起こるはずがなく、起きたら前提が崩れているもの。プログラムの誤りや、壊れたデータなど

例外を中心にした言語では、どちらにも`try`と`catch`を使いがちです。
Elixirでは、前者は戻り値で返し、後者は処理を止めます。

見分けるときは、「これが起きたとき、呼び出した側に、できることがあるか」と考えてみてください。
入力の誤りなら、利用者に直してもらえます。変数の取り違えなら、その場でできることはありません。
本章では、この2つを書き分けます。

## 成功と失敗を戻り値で表す

失敗しうる関数は、成功なら`{:ok, 値}`、失敗なら`{:error, 理由}`を返します。
これは言語の機能ではなく、標準ライブラリから外部のライブラリまで守られている約束です。

<span class="listing-number">**サンプルコード7-1**　file_read.exs</span>

```elixir
case File.read("settings.txt") do
  {:ok, text} -> IO.puts("読めた: #{text}")
  {:error, :enoent} -> IO.puts("設定がないので、既定の値を使う")
  {:error, reason} -> IO.puts("読めない: #{reason}")
end

# ! の付いた版は、失敗すると例外を投げる
try do
  File.read!("settings.txt")
rescue
  e in File.Error -> IO.puts("例外: #{e.reason}")
end
```

実行結果：

```
設定がないので、既定の値を使う
例外: enoent
```

`File.read/1`の中身を使うには、`{:ok, text}`と形を合わせなければなりません。
失敗する場合があることを、呼び出す側は見落としにくくなります。
`text = File.read("settings.txt")`と書くと、`text`に入るのは文字列ではなく、タプルです。文字列として使おうとしたところで失敗するので、確認を忘れたことに早く気づけます。
理由は、`:enoent`（ファイルがない）のようなアトムなので、理由ごとに対応を変えられます。

`!`の付いた`File.read!/1`は、中身をそのまま返し、失敗すると例外を投げます。
次のように選びます。

- なくても続けられるなら、`!`のないほうを使い、`case`で分ける
- ないと先へ進めないなら、`!`の付いたほうを使い、そこで止める

自分で関数を作るときも、この約束に合わせます。
失敗を`nil`や`-1`で返すと、理由が伝わらず、確認を忘れたまま先へ進んでしまいます。

例外処理との対応は、付録B「他言語との対応表」にもまとめています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/appendix/language-comparison/`</span>。

## withで成功の流れをつなぐ

名前と年齢の行を読み取ります。確認が3段階あるので、`case`だけで書くと入れ子になります。

<span class="listing-number">**サンプルコード7-2**　nested_case.exs</span>

```elixir
defmodule Entry do
  def parse(line) do
    case String.split(line, ",") do
      [name, text] ->
        case Integer.parse(text) do
          {age, ""} ->
            if age in 0..120,
              do: {:ok, {name, age}},
              else: {:error, :out_of_range}

          _ ->
            {:error, :not_a_number}
        end

      _ ->
        {:error, :bad_format}
    end
  end
end

for line <- ["花子,20", "花子", "太郎,二十", "次郎,999"] do
  IO.inspect(Entry.parse(line))
end
```

実行結果：

```
{:ok, {"花子", 20}}
{:error, :bad_format}
{:error, :not_a_number}
{:error, :out_of_range}
```

どの失敗がどの確認に対応するのかを、かっこの対応を追って読まなければなりません。
`with`を使うと、成功の流れだけを縦に並べられます。
`with`は、「成功している間だけ次へ進み、失敗したら、その失敗を持って抜ける」という書き方です。

<span class="listing-number">**サンプルコード7-3**　with.exs</span>

```elixir
defmodule Entry do
  def parse(line) do
    with {:ok, name, text} <- split(line),
         {:ok, age} <- to_integer(text),
         :ok <- check_range(age) do
      {:ok, {name, age}}
    end
  end

  # 失敗の形を、{:error, 理由} にそろえる小さな関数
  defp split(line) do
    case String.split(line, ",") do
      [name, text] -> {:ok, name, text}
      _ -> {:error, :bad_format}
    end
  end

  defp to_integer(text) do
    case Integer.parse(text) do
      {number, ""} -> {:ok, number}
      _ -> {:error, :not_a_number}
    end
  end

  defp check_range(age) when age in 0..120, do: :ok
  defp check_range(_age), do: {:error, :out_of_range}
end

for line <- ["花子,20", "花子", "太郎,二十", "次郎,999"] do
  IO.inspect(Entry.parse(line))
end
```

実行結果：

```
{:ok, {"花子", 20}}
{:error, :bad_format}
{:error, :not_a_number}
{:error, :out_of_range}
```

`with`は、`<-`の左のパターンに合う間、上から順に進みます。
全部合えば`do`のなかを実行し、途中で合わなければ、合わなかった値をそのまま返します。

4つの入力が、どの行まで進んだかを追ってみましょう。

| 入力 | 止まった行 | `parse/1`の戻り値 |
|---|---|---|
| `花子,20` | なし（3行とも合った） | `{:ok, {"花子", 20}}` |
| `花子` | 1行目の`split/1` | `{:error, :bad_format}` |
| `太郎,二十` | 2行目の`to_integer/1` | `{:error, :not_a_number}` |
| `次郎,999` | 3行目の`check_range/1` | `{:error, :out_of_range}` |

止まった行より後ろは、実行されていません。そして、止まった行の関数が返した値が、そのまま`parse/1`の戻り値になっています。
`parse/1`のなかに`{:error, ...}`と書いていないのに、失敗が返るのは、このためです。

「そのまま返す」という性質は、便利な反面、間違いのもとにもなります。
`to_integer/1`を使わず、`{age, ""} <- Integer.parse(text)`と直接書いて、`花子,20歳`を渡したら、何が返るでしょうか。
答えは`{20, "歳"}`です。`Integer.parse/1`が返した値が、加工されずに出てきました。失敗の形をそろえる小さな関数は、これを防ぐためにあります。

例外を使う書き方とも、比べておきます。

※ここではJavaで表現しますが、C#やPythonでも、同じような形になります。

<span class="listing-number">**サンプルコード7-3**　EntryParser.java</span>

```java
record Entry(String name, int age) {}

Entry parse(String line) {
    String[] parts = line.split(",");
    if (parts.length != 2) {
        throw new IllegalArgumentException("形が違う");
    }
    // 数でなければ、parseInt が NumberFormatException を投げる
    int age = Integer.parseInt(parts[1]);
    if (age < 0 || age > 120) {
        throw new IllegalArgumentException("範囲の外");
    }
    return new Entry(parts[0], age);
}

void main() {
    for (var line : List.of("花子,20", "花子", "太郎,二十", "次郎,999")) {
        try {
            IO.println(parse(line));
        } catch (NumberFormatException e) {
            IO.println("数ではない");
        } catch (IllegalArgumentException e) {
            IO.println(e.getMessage());
        }
    }
}
```

実行結果：

```
Entry[name=花子, age=20]
形が違う
数ではない
範囲の外
```

`parse`の本体は、すっきりしています。失敗したときの話が、すべて呼び出した側の`catch`に移ったからです。
一方で、`parse`の1行目を見ても、どんな失敗があるのかはわかりません。ここで投げている例外は、捕まえ忘れてもコンパイルエラーにならず、ずっと上の呼び出し元まで飛んでいきます。

Elixirの`parse/1`は、失敗も普通の戻り値です。`{:error, :out_of_range}`を変数に入れたり、リストに集めたり、ほかのプロセスに送ったりできます。
処理の流れが途中で飛ばないので、上から下に読むだけで済みます。
その代わり、呼び出す側は、毎回どちらの形かを確かめます。手間と引き換えに、失敗が目に見えるようになる、と考えてください。

`with`には`else`を付けて、失敗を場合分けすることもできます。
しかし、`else`に節がいくつも並ぶと、どの段階で失敗した値なのかがわからなくなります。
例のように、各段階を小さな関数にして、失敗の形を`{:error, 理由}`にそろえましょう。`else`は、たいてい要らなくなります。

第4章のパイプ演算子と迷ったら、失敗するかどうかで選びます。
必ず成功する変換は`|>`、途中でやめることがある流れは`with`です。

## 例外を使う場面

Elixirにも例外はあります。`raise`で投げ、`rescue`で捕まえます。

<span class="listing-number">**サンプルコード7-4**　exceptions.exs</span>

```elixir
defmodule Settings do
  # 起動時に必ず要る値。なければ、続けても意味がない
  def fetch!(settings, key) do
    case Map.fetch(settings, key) do
      {:ok, value} -> value
      :error -> raise ArgumentError, "設定 #{key} がありません"
    end
  end
end

IO.puts(Settings.fetch!(%{port: 4000}, :port))

try do
  Settings.fetch!(%{port: 4000}, :host)
rescue
  e in ArgumentError -> IO.puts("捕まえた: #{e.message}")
after
  IO.puts("後片付け")
end
```

実行結果：

```
4000
捕まえた: 設定 host がありません
後片付け
```

使う場面は限られます。

- `raise`は、続けても意味がない場合に使う。起動時に必要な設定がない場合など
- `rescue`は、例外を投げる外部のライブラリを、`{:error, 理由}`に変換する境界で使う
- `after`は、開いたファイルを閉じるような、後片付けに使う

締め切り後の投票のような、日常的に起こることには使いません。
`raise`は、処理の流れを変える近道としても使いません。
例外を捕まえてログに書き、何もなかったように続けるコードも避けます。前提が崩れたまま動き続けて、原因から離れた場所で問題が起きるからです。

`after`にも限界があります。プロセスが外から強制終了されると、`after`は実行されません。
確実な後片付けは、第3部で、ほかのプロセスに見張らせて実現します。

## 想定外は落とすという選択

では、起こるはずのない状態を見つけたら、どうするのでしょうか。
答えは、無理に続けず、プロセスごと終わらせることです。

<span class="listing-number">**サンプルコード7-5**　let_it_crash.exs</span>

```elixir
Logger.configure(level: :none)
parent = self()

# 票の数が負になるという、ありえない状態を見つけたら止まる
{pid, ref} =
  spawn_monitor(fn ->
    votes = -1
    true = votes >= 0
    send(parent, :saved)
  end)

receive do
  {:DOWN, ^ref, :process, ^pid, {reason, _stack}} ->
    IO.inspect(reason, label: "止まった理由")
end

receive do
  :saved -> IO.puts("おかしな値が保存された")
after
  0 -> IO.puts("おかしな値は保存されていない")
end

IO.puts("このプロセスは動き続けている")
```

実行結果：

```
止まった理由: {:badmatch, false}
おかしな値は保存されていない
このプロセスは動き続けている
```

`spawn_monitor/1`は、新しいプロセスを起動し、その終わりを知らせてもらう関数です。
`true = votes >= 0`は、「票の数は0以上のはずだ」という前提を書いた行です。前提が崩れたので、プロセスはそこで止まり、おかしな値は保存されませんでした。
見ていた側のプロセスは、影響を受けずに動き続けています。

この考え方を、**let it crash**（落ちるままにする）と呼びます。
エラー処理を怠けることではありません。予想できる失敗は、これまでどおり値で返します。
予想できない失敗についてだけ、壊れた状態で続けるのをやめ、正しい初期状態からはじめ直すのです。

動きのおかしくなったパソコンを、再起動して直した経験はないでしょうか。
長く動くうちに積み重なった、おかしな状態を捨てるので、原因がわからなくても直ることがあります。
Erlang VMでは、それを機械ごとではなく、小さなプロセスごとに、自動で行います。

安心して落とせるのは、次の3つがそろっているからです。

- プロセスはメモリを分けているので、壊れた状態がほかに広がらない
- 終わったことが、見張っているプロセスに伝わる
- 監視役が、新しいプロセスを起動し直す

第1章の`restart.exs`では、3つ目を体験しました。しくみは第3部で作ります。
なお、データベースの停止のように、起動し直しても直らない原因もあります。落とせば何でも解決するわけではありません。

## QuickPollを育てる

第6章で残っていた問題を、エラーの値で直します。

<span class="listing-number">**サンプルコード7-6**　poll.exs</span>

```elixir
defmodule Poll do
  @enforce_keys [:title, :options]
  defstruct [:title, :options, status: :open, votes: %{}]

  def new(title, options) when length(options) >= 2 do
    {:ok, %Poll{title: title, options: options}}
  end

  def new(_title, _options), do: {:error, :too_few_options}

  def vote(%Poll{status: :closed}, _voter, _option) do
    {:error, :closed}
  end

  def vote(%Poll{} = poll, voter, option) do
    if option in poll.options do
      {:ok, %{poll | votes: Map.put(poll.votes, voter, option)}}
    else
      {:error, :unknown_option}
    end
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

with {:ok, poll} <- Poll.new("昼食", ["カレー", "寿司"]),
     {:ok, poll} <- Poll.vote(poll, "花子", "寿司") do
  IO.inspect(Poll.results(poll))
  IO.inspect(Poll.vote(poll, "太郎", "ピザ"))
  IO.inspect(Poll.vote(Poll.close(poll), "太郎", "寿司"))
end

IO.inspect(Poll.new("昼食", ["カレー"]))
```

実行結果：

```
[{"寿司", 1}, {"カレー", 0}]
{:error, :unknown_option}
{:error, :closed}
{:error, :too_few_options}
```

`vote/3`は、終了した投票には`{:error, :closed}`、選択肢にない投票先には`{:error, :unknown_option}`を返すようになりました。
終了しているかどうかは、`if`ではなく、関数の節で分けています。

画面に「この投票は終了しました」と表示するのか、別の言葉にするのかは、この関数では決めません。
理由をアトムで返しておけば、あとで作る画面が、それぞれの見せ方を選べます。

これで、プロセスもデータベースも使わない、QuickPollの中心部ができました。
この構造体と関数が、本書の最後まで計算を担当します。

## つまずきやすいところ

失敗を戻り値で受け取る書き方に慣れるまで、よく起こる間違いが2つあります。

<span class="listing-number">**サンプルコード7-7**　always_true.exs</span>

```elixir
result = File.read("ない設定.txt")

# {:error, 理由} も「偽ではない値」なので、真になる
if result, do: IO.puts("if: 読めたことにされてしまう")

case result do
  {:ok, text} -> IO.puts("case: #{text}")
  {:error, reason} -> IO.puts("case: 読めない（#{reason}）")
end

# with は、合わなかった値を、加工せずにそのまま返す
port = fn settings ->
  with {:ok, text} <- Map.fetch(settings, :port),
       {number, ""} <- Integer.parse(text) do
    {:ok, number}
  end
end

IO.inspect(port.(%{port: "4000"}), label: "正しい設定")
IO.inspect(port.(%{}), label: "キーがない")
IO.inspect(port.(%{port: "40x"}), label: "数でない")
```

実行結果：

```
if: 読めたことにされてしまう
case: 読めない（enoent）
正しい設定: {:ok, 4000}
キーがない: :error
数でない: {40, "x"}
```

### タプルを、そのままifに渡さない

ファイルがないのに、`if`は「読めた」ほうに進みました。
第3章で見たとおり、偽になるのは`false`と`nil`だけです。`{:error, :enoent}`は、失敗を表していても、値としては真です。

結果のタプルは、`if`ではなく`case`か`with`で受け取ります。
真偽値だけがほしいときは、`File.exists?/1`のように、名前が`?`で終わる関数を使います。

### withが返すのは、合わなかった値そのもの

下の3行を見比べてください。成功したときは`{:ok, 4000}`ですが、失敗の形がそろっていません。
`Map.fetch/2`は、キーがないと`:error`だけを返します。`Integer.parse/1`は、読めたところまでの数と、残りの文字を返します。
`with`は、合わなかった値に手を加えず、そのまま返します。そのため、`{40, "x"}`という、成功にも見える値が外に出てしまいました。

呼び出す側に`{:error, 理由}`を約束したいなら、サンプルコード7-3のように、それぞれの段階を小さな関数にして、失敗の形を先にそろえます。
`with`を書いたら、「それぞれの行は、失敗したときに何を返すか」を、1行ずつ確かめる習慣を付けてください。

## 本章のまとめ

本章では、想定できる失敗は戻り値で返し、想定外の失敗では無理に続けない方針を学びました。

- 失敗しうる関数は、`{:ok, 値}`か`{:error, 理由}`を返す
- 途中でやめることがある流れは、`with`でつなぐ
- 例外は、続けても意味がない場合に絞る
- 前提が崩れたら、壊れた状態で続けず、プロセスを終わらせる

## 章末演習

本章の演習課題は、GitHubリポジトリに用意しています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/exercises/chapter07/`</span>。
実際に手を動かしてコードを確認しながら理解を深めてください。

### 次のステップ

型によって振る舞いを変える方法を、継承を使わずに実現します。
基礎課題が完了したら、次の章に進みましょう。
