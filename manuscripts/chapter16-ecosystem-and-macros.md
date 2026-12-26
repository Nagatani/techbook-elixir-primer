# <b>16章</b> <span>ライブラリ・Erlang資産・マクロ</span><small>エコシステムを使いこなす</small>

## 本章の学習目標

- Hexのパッケージを選んで導入できる
- ElixirからErlangのモジュールを呼び出せる
- マクロの展開結果を読み、使う場面を判断できる

## 独特な記法の裏側では、何が起きているのか

ここまで、いくつかのことを「あとで説明する」と言って先に進みました。

- `:timer`や`:ets`のように、小文字で始まる名前は何なのか
- `use GenServer`と書くと、何が起こるのか
- `assert`は、なぜ`==`の左右の値を表示できるのか

どれも、Elixirの外側にあるものとの境目にかかわる話です。
本章では、公開されたライブラリ、Erlangの資産、マクロの順に、その境目を見ていきます。

## Hexでパッケージを使う

Elixirのライブラリは、**Hex**（`https://hex.pm`）で公開されています。Mavenのセントラルリポジトリや、npmにあたるものです。
文書は、どのライブラリも同じ形で公開され、関数の説明と例を同じ操作で読めます。

使うには、`mix.exs`の`deps`に名前とバージョンを書き、`mix deps.get`を実行します。

```elixir
defp deps do
  [
    {:req, "~> 0.7"}
  ]
end
```

バージョンの指定には、`~>`をよく使います。意味を確かめておきましょう。

<span class="listing-number">**サンプルコード16-1**　versions.exs</span>

```elixir
versions = ["0.7.5", "0.7.9", "0.8.0", "1.0.0", "1.4.0", "2.0.0"]

for requirement <- ["~> 0.7", "~> 0.7.5", "~> 1.0", ">= 1.0.0"] do
  matched = Enum.filter(versions, &Version.match?(&1, requirement))
  IO.puts("#{String.pad_trailing(requirement, 9)} #{inspect(matched)}")
end
```

実行結果：

```
~> 0.7    ["0.7.5", "0.7.9", "0.8.0"]
~> 0.7.5  ["0.7.5", "0.7.9"]
~> 1.0    ["1.0.0", "1.4.0"]
>= 1.0.0  ["1.0.0", "1.4.0", "2.0.0"]
```

`~>`は、「書いた桁の、最後の1つだけは増えてもよい」という指定です。
`~> 0.7`なら1.0の手前まで、`~> 0.7.5`なら0.8の手前まで、に合います。
1.0より前のライブラリは、2番目の数字が変わるときにも、使い方が変わることがあります。慎重にいくなら、3桁まで書いてください。

実際に選ばれたバージョンは、`mix.lock`に記録されます。
このファイルをGitに入れておけば、ほかの人やCIでも、同じバージョンが使われます。新しくしたいときは、`mix deps.update req`のように、名前を指定して更新します。

### ライブラリを選ぶとき

名前で検索すると、似たものがいくつも見つかります。次の点を見比べてください。

- 最後の更新と、Elixirの新しいバージョンへの対応
- 週ごとのダウンロード数。使う人が多いほど、問題が早く見つかる
- 文書に、すぐ試せる例があるか
- 依存しているライブラリの数

足す前に、標準の機能で済まないかも確かめます。
たとえばJSONは、1.18から標準の`JSON`モジュールで読み書きできます。古い記事が勧める`Jason`は、単純な用途なら、もう必要ありません。

`mix hex.audit`は、作者が取り下げたバージョンや、公表されている脆弱性のあるバージョンを使っていないかを調べます。CIに加えておくと安心です。

## Erlangの資産を呼び出す

ElixirのモジュールとErlangのモジュールは、コンパイルすると同じ形になります。
変換の層を挟まずに、そのまま呼び出せます。

<span class="listing-number">**サンプルコード16-2**　erlang_lib.exs</span>

```elixir
# 暗号の部品。改ざんを見つけるための要約値を作る
hash = :crypto.hash(:sha256, "寿司")
IO.puts("要約: #{hash |> Base.encode16() |> binary_part(0, 16)}")

# 先に入れたものから取り出す、行列
queue = :queue.in("太郎", :queue.in("花子", :queue.new()))
{{:value, first}, rest} = :queue.out(queue)
IO.puts("先頭: #{first}、残り: #{:queue.len(rest)}人")

# 文字リストを求める関数には、変換して渡す
{:ok, address} = :inet.parse_address(~c"192.168.0.10")
IO.inspect(address, label: "住所")
```

実行結果：

```
要約: B66B04C2509A7C34
先頭: 花子、残り: 1人
住所: {192, 168, 0, 10}
```

`:crypto`は、Erlangの`crypto`モジュールです。Erlangのモジュール名は小文字のアトムなので、Elixirからは`:`を付けて書きます。
これまで使ってきた`:timer.tc/1`や`:ets.insert/2`も、同じしくみでした。

標準でそろっているものを、いくつか挙げておきます。

| モジュール | できること |
|---|---|
| `:crypto` | 要約値、暗号化、安全な乱数 |
| `:queue` | 先に入れたものから取り出す行列 |
| `:rand` | 乱数 |
| `:math` | 三角関数や対数 |
| `:zip` | 圧縮ファイルの読み書き |

Mixプロジェクトで使うときは、注意が1つあります。
`:crypto`のように、別の部品として提供されるものは、`mix.exs`の`extra_applications`に加えます。書き忘れると、手元で動いても、公開用にまとめたときに見つからなくなることがあります。

```elixir
def application do
  [extra_applications: [:logger, :crypto]]
end
```

### 文字列の違いに気を付ける

例の`~c"192.168.0.10"`は、文字リストです。
Erlangの古くからある関数には、文字列を「文字コードのリスト」で受け取るものがあります。`"..."`を渡すと、エラーになるか、思わぬ結果になります。
文書の型の欄に`string()`とあれば文字リスト、`binary()`や`unicode:chardata()`とあれば、Elixirの文字列を渡せます。
変数の値を渡すときは、`String.to_charlist/1`で変換します。

### Erlangのコードを読む

書けなくても、読めると役に立ちます。
OTPの文書や、エラーの表示、多くのライブラリは、Erlangで書かれているからです。
投票を数えるGenServerを、Erlangで書いたものを見てみましょう。

<span class="listing-number">**サンプルコード16-2**　tally.erl</span>

```erlang
%% 投票を数えるgen_server。Elixirから呼び出す。
-module(tally).
-behaviour(gen_server).

-export([start_link/0, vote/2, votes/1]).
-export([init/1, handle_call/3, handle_cast/2]).

%% 公開関数。?MODULE は、このモジュールの名前に置き換わる
start_link() ->
    gen_server:start_link(?MODULE, [], []).

vote(Pid, Option) ->
    gen_server:cast(Pid, {vote, Option}).

votes(Pid) ->
    gen_server:call(Pid, votes).

%% コールバック
init([]) ->
    {ok, #{}}.

handle_call(votes, _From, Votes) ->
    {reply, Votes, Votes}.

handle_cast({vote, Option}, Votes) ->
    Add = fun(N) -> N + 1 end,
    {noreply, maps:update_with(Option, Add, 1, Votes)}.
```

第10章の`Counter`と見比べると、形は同じです。違いは、次の3つを押さえれば読めます。

1. 大文字で始まるのは変数、小文字で始まるのはアトム。`Votes`は変数、`votes`は`:votes`にあたる
2. 区切りは3種類。`,`は次の式へ、`;`は次の節へ続き、`.`で関数が終わる
3. モジュールの関数は`:`で呼ぶ。`gen_server:call(Pid, votes)`は、Elixirの`:gen_server.call(pid, :votes)`にあたる

ElixirのGenServerは、この`gen_server`を、使いやすく包んだものです。ここでは雰囲気がつかめれば十分です。1行ずつの読み方は、第22章で説明します。

このファイルを、Elixirから呼び出します。

<span class="listing-number">**サンプルコード16-2**　tally.exs</span>

```elixir
# Mixプロジェクトなら、src/ に置くだけでコンパイルされる
{:ok, :tally, code} = :compile.file(~c"tally.erl", [:binary])
{:module, :tally} = :code.load_binary(:tally, ~c"tally.erl", code)

{:ok, pid} = :tally.start_link()
:tally.vote(pid, "カレー")
:tally.vote(pid, "カレー")
IO.inspect(:tally.votes(pid), label: "ErlangのGenServer")

# 監視ツリーの子にもできる
child = %{id: :tally, start: {:tally, :start_link, []}}
{:ok, sup} = Supervisor.start_link([child], strategy: :one_for_one)
IO.inspect(Supervisor.count_children(sup).active, label: "子の数")
```

実行結果：

```
ErlangのGenServer: %{"カレー" => 2}
子の数: 1
```

Mixプロジェクトなら、`src/`というフォルダーに`.erl`を置くだけで、一緒にコンパイルされます。
Erlangで書かれたGenServerが、そのままElixirのスーパーバイザーの子になりました。
30年近く使われてきた通信やデータベースの部品を、書き直さずに使えるということです。

エラーの表示にも、Erlangの名前が残っています。
`badarg`は引数が正しくないこと、`noproc`は相手のプロセスがいないこと、`normal`と`shutdown`は正常な終了を表します。
よく出会うものは、付録C「Elixirのよくあるエラーと対処法」にまとめました<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/appendix/common-errors/`</span>。

## マクロのしくみ

残りの2つの疑問は、どちらも**マクロ**の話です。
マクロは、コンパイルのときに、コードを受け取って別のコードに置き換える関数です。

出発点は、Elixirでは、コードも普通のデータとして表せることです。

<span class="listing-number">**サンプルコード16-3**　quote.exs</span>

```elixir
IO.inspect(quote(do: 1 + 2), label: "1 + 2")
IO.inspect(quote(do: vote(poll, "寿司")), label: "関数の呼び出し")

# データなので、組み立てたり、文字列に戻したりできる
code = {:+, [], [1, {:*, [], [2, 3]}]}
IO.puts("組み立てたコード: #{Macro.to_string(code)}")
{value, _} = Code.eval_quoted(code)
IO.puts("実行した結果: #{value}")

# if も |> もマクロ。コンパイルのときに、別のコードに置き換わる
show = fn label, code ->
  expanded = Macro.expand_once(code, __ENV__)
  IO.puts("\n#{label}\n#{Macro.to_string(expanded)}")
end

show.("if の正体", quote(do: if(open?, do: :vote, else: :closed)))
show.("|> の正体", quote(do: votes |> Map.values() |> Enum.frequencies()))
```

実行結果：

```
1 + 2: {:+, [context: Elixir, imports: [{1, Kernel}, {2, Kernel}]], [1, 2]}
関数の呼び出し: {:vote, [], [{:poll, [], Elixir}, "寿司"]}
組み立てたコード: 1 + 2 * 3
実行した結果: 7

if の正体
case open? do
  x when :erlang.orelse(:erlang."=:="(x, false), :erlang."=:="(x, nil)) -> :closed
  _ -> :vote
end

|> の正体
Enum.frequencies(votes |> Map.values())
```

`quote`は、書かれたコードを実行せず、データとして返します。
`1 + 2`は、`{:+, 付加情報, [1, 2]}`というタプルになりました。関数の名前、付加情報、引数の3つ組です。どんなに長いプログラムも、この形の組み合わせで表されています。

ただのデータなので、自分で組み立てることもできます。
3行目では、タプルを書いて`1 + 2 * 3`を作りました。

後半では、`if`と`|>`が、コンパイルのときに何に置き換わるかを表示しています。
`if`の正体は、`case`でした。`false`と`nil`のときだけ`else`に進むという第3章の説明が、そのままコードに現れています。
`|>`は、左の式を、右の関数の1番目の引数に移すだけです。
`def`や`defmodule`も、マクロです。ほかの言語なら文法に組み込まれているものの多くが、Elixirではライブラリとして書かれています。

### 関数では書けないものを、マクロで書く

マクロが必要になるのは、どんなときでしょうか。
テストの`assert`のように、「比べた結果」だけでなく、「何を比べたか」も表示したい場面で考えます。

まず、関数だけで書く場合です。

※ここではJavaで表現しますが、関数の引数が、先に計算されてから渡される言語なら、同じ制限があります。

<span class="listing-number">**サンプルコード16-4**　Checks.java</span>

```java
// 届くのは、比べたあとの結果だけ
void check(boolean ok) {
    IO.println(ok ? "成功" : "失敗: 理由はわからない");
}

// 比べる前の値を、2つに分けて渡してもらう
void checkEquals(Object left, Object right) {
    if (Objects.equals(left, right)) IO.println("成功");
    else IO.println("失敗: 左は" + left + "、右は" + right);
}

void main() {
    var votes = Map.of("花子", "寿司");
    check(votes.size() == 2);
    checkEquals(votes.size(), 2);
}
```

実行結果：

```
失敗: 理由はわからない
失敗: 左は1、右は2
```

`check`に届くのは、比べたあとの`false`だけです。元の式が何だったのかは、もうわかりません。
JUnitなどでは、`assertEquals`のように、比べる前の値を2つに分けて渡してもらうことで解決しています。比べ方の種類だけ、関数が増えていきます。

Elixirのマクロは、計算する前のコードを受け取れます。

<span class="listing-number">**サンプルコード16-4**　first_macro.exs</span>

```elixir
defmodule Check do
  # 関数は、計算が済んだ値しか受け取れない
  def by_function(true), do: "成功"
  def by_function(false), do: "失敗: 理由はわからない"

  # マクロは、計算する前のコードを受け取れる
  defmacro by_macro({operator, _, [left, right]} = code) do
    text = Macro.to_string(code)

    quote do
      # 引数の式を2回計算しないように、先に変数へ入れる
      left = unquote(left)
      right = unquote(right)

      if unquote(operator)(left, right) do
        "成功"
      else
        "失敗: #{unquote(text)}（左は#{inspect(left)}、" <>
          "右は#{inspect(right)}）"
      end
    end
  end
end

defmodule Demo do
  require Check

  def run do
    votes = %{"花子" => "寿司"}
    left = "外側の変数"

    IO.puts("関数:   #{Check.by_function(map_size(votes) == 2)}")
    IO.puts("マクロ: #{Check.by_macro(map_size(votes) == 2)}")
    # マクロの中の left とは、混ざらない
    IO.puts("left は変わらない: #{left}")
  end
end

Demo.run()
```

実行結果：

```
関数:   失敗: 理由はわからない
マクロ: 失敗: map_size(votes) == 2（左は1、右は2）
left は変わらない: 外側の変数
```

`by_macro`は、`map_size(votes) == 2`という式そのものを受け取り、演算子と、左右の式に分けています。
左右の値も、元の式の文字も表示できました。ExUnitの`assert`が、`==`でも`>`でも、同じ書き方で詳しい表示を出せるのは、このためです。

`quote`のなかの`unquote(left)`は、「ここに、受け取ったコードを埋め込む」という指定です。
文字列の`#{}`と同じことを、コードに対してしている、と考えるとわかりやすくなります。

最後の行も確かめてください。マクロのなかで`left`という変数を使っても、呼び出した側の`left`は変わりませんでした。
マクロのなかの変数は、外の変数と自動で区別されます。

## useを読み解き、マクロを控える

`use GenServer`で書き加えられるものを、使わない場合と比べます。

<span class="listing-number">**サンプルコード16-5**　what_use_does.exs</span>

```elixir
defmodule WithUse do
  use GenServer, restart: :transient

  @impl true
  def init(state), do: {:ok, state}
end

defmodule WithoutUse do
  @behaviour GenServer

  @impl true
  def init(state), do: {:ok, state}
end

functions = fn module ->
  module.__info__(:functions)
  |> Enum.map_join("、", fn {name, arity} -> "#{name}/#{arity}" end)
end

IO.puts("use あり: #{functions.(WithUse)}")
IO.puts("use なし: #{functions.(WithoutUse)}")
IO.inspect(WithUse.child_spec(:arg), label: "加わった child_spec")

# use は、相手の __using__ マクロを呼ぶだけ
code = quote(do: use(GenServer, restart: :transient))

IO.puts(
  "\nuse の正体\n#{Macro.to_string(Macro.expand_once(code, __ENV__))}"
)

# use がなくても、動くGenServerは書ける
{:ok, pid} = GenServer.start(WithoutUse, 0)
IO.inspect(:sys.get_state(pid), label: "\nuse なしの状態")
```

実行結果：

```
use あり: child_spec/1、code_change/3、handle_call/3、handle_cast/2、handle_info/2、init/1、terminate/2
use なし: init/1
加わった child_spec: %{id: WithUse, restart: :transient, start: {WithUse, :start_link, [:arg]}}

use の正体
(
  require GenServer
  GenServer.__using__(restart: :transient)
)

use なしの状態: 0
```

`use GenServer`は、`GenServer.__using__/1`というマクロの呼び出しに置き換わりました。
書き加えられたのは、`child_spec/1`と、書かなかったコールバックの既定の動きです。第8章で説明した、「相手が用意したコードを、その場所へ書き加える」しくみの正体です。

`use`を使わなくても、GenServerは動きました。
便利な既定値をまとめて加えているだけで、特別な力を与えているわけではありません。

知らない`use`に出会ったら、次の順で調べます。

1. そのモジュールの文書で、「When you `use`」のような説明を探す
2. IExで`Module.__info__(:functions)`を実行し、増えた関数を見る
3. ソースコードの`defmacro __using__`を読む

### 自分で書く前に、関数で済まないかを考える

マクロは強力ですが、読む人には負担になります。
呼び出しているところを見ても、どんなコードに変わるのかがわかりません。エラーも、書いた覚えのない場所を指すことがあります。

「処理の時間を測る」「失敗したらやり直す」のような、前後に処理を足したいだけの場面では、マクロは要りません。関数を受け取る関数で書けます。

```elixir
def measure(label, fun) do
  {time, result} = :timer.tc(fun)
  IO.puts("#{label}: #{time}マイクロ秒")
  result
end
```

使う側は、`measure("集計", fn -> Poll.results(poll) end)`と書きます。
`fn`と`end`の数文字を省くためだけに、マクロにするのはやめておきましょう。

書いてよいのは、元のコードの形そのものが必要なときか、コンパイルのときに済ませたい計算があるときです。
普段のアプリケーション開発で、自分のマクロが必要になることは、めったにありません。読んで意味がわかれば十分です。

## QuickPollを育てる

投票が締め切られたら、結果を外部のサービスに知らせます。チャットへの投稿や、別のシステムへの連携を想定しています。
ここからは、完成形のプロジェクト`sample-code/quick_poll/`を見ていきます。

HTTPで送る部品には、`Req`というライブラリを使います。

<span class="listing-number">**サンプルコード16-6**　quick_poll/lib/quick_poll/notifier/webhook.ex</span>

```elixir
defmodule QuickPoll.Notifier.Webhook do
  @moduledoc """
  決められたURLへ、結果をJSONで送る。

  URLは運用する人が設定で決める。利用者が入力したURLへ送る作りにすると、
  サーバーの内側へのアクセスに悪用されるので、別の対策が要る。
  """
  @behaviour QuickPoll.Notifier
  require Logger

  @impl true
  def closed(id, poll, opts) do
    results =
      for {label, votes} <- QuickPoll.Poll.results(poll),
          do: %{label: label, votes: votes}

    defaults = [
      json: %{id: id, title: poll.title, results: results},
      # 再送で2回届いても、受け手が同じ知らせだと見分けられる
      headers: [{"idempotency-key", "poll-closed-" <> id}],
      receive_timeout: 5_000,
      # POSTは、指定しなければ再送されない
      retry: :transient,
      max_retries: 3,
      redirect: false
    ]

    case Req.post(Keyword.merge(defaults, opts)) do
      {:ok, %{status: status}} when status in 200..299 -> :ok
      {:ok, %{status: status}} -> failed(id, {:status, status})
      {:error, error} -> failed(id, error)
    end
  end

  defp failed(id, reason) do
    # URLには秘密の値が含まれることがあるので、記録しない
    message = "結果を知らせられなかった: #{inspect(reason)}"
    Logger.warning(message, poll_id: id)
    {:error, reason}
  end
end
```

`QuickPoll.Notifier`のビヘイビアを、第14章とは別の形で実装したものです。どの投票かを伝えるために、引数にidを加えました。

結果をマップにして`json:`に渡すと、JSONへの変換と、必要なヘッダーの設定まで、`Req`がしてくれます。
1行で送ることもできますが、外部とのやり取りでは、失敗したときの動きを決めておく必要があります。

- `receive_timeout:`で、相手が黙り込んだときに待つ時間を決める
- `retry: :transient`で、時間切れや、相手側の一時的なエラーのときだけ送り直す
- `redirect: false`で、思わぬ送り先へ転送されないようにする

`Req`は、POSTを自動では送り直しません。同じ注文が2回届くような事故を防ぐためです。
ここでは送り直すことにした代わりに、`idempotency-key`という目印を付けました。2回届いても、受け手が同じ知らせだと見分けられます。第10章の「時間切れになっても、仕事は続いている」という話が、外部のサービスでも同じように当てはまります。

### 投票のプロセスから切り離す

この処理を、投票サーバーのなかで直接呼んではいけません。相手の返事を待つ間、投票も閲覧も止まってしまいます。
第13章の`Task.Supervisor`の下で、別のプロセスに任せます。

<span class="listing-number">**サンプルコード16-6**　quick_poll/lib/quick_poll/notifier.ex（抜粋）</span>

```elixir
  def notify_closed(id, poll) do
    case Application.get_env(:quick_poll, :notifier) do
      nil ->
        :ok

      {module, arg} ->
        {:ok, _pid} =
          Task.Supervisor.start_child(
            QuickPoll.TaskSupervisor,
            module,
            :closed,
            [id, poll, arg]
          )

        :ok
    end
  end
```

送り先は、設定から読みます。設定がなければ、何も送りません。
開発中は送らず、本番だけで送る、という切り替えが、コードを変えずにできます。

テストでは、本物の通信をせず、`Req`の`plug:`という指定で、受け手の役をする関数に届けます。
相手が一時的なエラーを2回返しても、3回目で届くことや、返事をしない相手がいても、投票が待たされないことを確かめています。

それでも、必ず届く保証はありません。
送る前にErlang VMが止まれば、知らせは失われます。支払いのように、絶対に落とせない知らせなら、「送る予定」をデータベースに書いてから送り、済んだものに印を付けます。
そのためのライブラリとして、`Oban`がよく使われています。

## 本章のまとめ

本章では、Elixirの外側にある資産と、コードを書き換えるしくみを学びました。

- ライブラリはHexで探し、`mix.lock`をGitに入れてバージョンをそろえる
- Erlangのモジュールは、`:`を付けるだけで呼び出せる。文字列と文字リストの違いに気を付ける
- コードはデータとして表され、マクロはコンパイルのときにコードを置き換える
- `use`は、相手のマクロを呼び出し、自分のモジュールにコードを加える
- 関数で書けるものは、関数で書く

## 章末演習

本章の演習課題は、GitHubリポジトリに用意しています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/exercises/chapter16/`</span>。
実際に手を動かしてコードを確認しながら理解を深めてください。

### 次のステップ

ここまでの部品を土台に、Webアプリケーションを作り始めます。
基礎課題が完了したら、次の章に進みましょう。
