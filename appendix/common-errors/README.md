# 付録C Elixirのよくあるエラーと対処法

学びはじめに出会いやすいものを、15件にまとめました。1〜10は、エラーが表示されるものです。11〜15は、**エラーにならずに、違う結果になる**ものです。

どれも、直す前と直した後のコードがあります。このフォルダーで`elixir before/02_match_error.exs`のように実行すると、同じ表示を自分で確かめられます。

ほかのエラーや警告も含めた41件の一覧は、[エラー図鑑](../../docs/research/errors/README.md)にあります。

## エラーの読み方

1. 丸かっこのなかの名前で、種類を知る
2. 続く説明で、合わなかった実際の値を見る
3. 自分のファイル名と行番号がある、最初の行を探す
4. その値を作った行まで、さかのぼる

止まった行と、間違えた行は、同じとは限りません。1〜10のうち半分ほどは、間違いが別の行にあります。

## 表示から探す

| 番号 | 表示や症状 | まず疑うこと | 章 |
|---|---|---|---|
| [1](#1-undefined-variable) | `undefined variable` | `if`などのなかで付けた名前を、外で使っている | 3 |
| [2](#2-matcherror) | `MatchError` | 失敗の戻り値を、成功の形で受けている | 3 |
| [3](#3-caseclauseerror) | `CaseClauseError` | 来る値の種類を、数え落としている | 3 |
| [4](#4-functionclauseerror) | `FunctionClauseError` | 引数の種類か順番が違う | 4 |
| [5](#5-undefinedfunctionerror) | `UndefinedFunctionError` | 名前か引数の数が違う | 2、4 |
| [6](#6-badmaperror) | `BadMapError` | `nil`を、マップのつもりで使っている | 6 |
| [7](#7-keyerror) | `KeyError` | 文字列のキーと、アトムのキーの取り違え | 6 |
| [8](#8-protocolundefinederror) | `Protocol.UndefinedError` | 文字列にできない値を、埋め込んでいる | 8 |
| [9](#9-genservercallの時間切れ) | `GenServer.call`の時間切れ | サーバーが、遅い処理をしている | 10 |
| [10](#10-genservercallのno-process) | `GenServer.call`の`no process` | 起動していないか、すでに終わっている | 10、12 |
| [11](#11-forのなかで足したのに0のまま) | `for`のなかで足したのに、0のまま | 外の名前が変わると思っている | 3、5 |
| [12](#12-上限を超えたのに通ってしまう) | 上限を超えたのに、通ってしまう | ないキーを読んで、`nil`と比べている | 6 |
| [13](#13-失敗したのに成功の側へ進む) | 失敗したのに、成功の側へ進む | `{:error, 理由}`を、偽だと思っている | 7 |
| [14](#14-日付の前後が逆になる) | 日付の前後が逆になる | 構造体を、`>`で比べている | 6 |
| [15](#15-送ったはずの返事が届かない) | 送ったはずの返事が届かない | `self()`を、別のプロセスで呼んでいる | 9 |

## エラーが表示されるもの

### 1. `undefined variable`

直す前のコードは、[before/01_undefined_variable.exs](before/01_undefined_variable.exs)です。

```elixir
count = 3

if count > 0 do
  label = "#{count}票"
end

IO.puts(label)
```

実行すると、次のように表示されます。

```text
    error: undefined variable "label"
    │
  7 │ IO.puts(label)
    │         ^^^^^
    │
    └─ before/01_undefined_variable.exs:7:9
```

#### 起きたこと

`label`という変数がない、というコンパイルエラーです。1行も実行されていません。先に出る「使われていない」という警告も、同じ原因から来ています。

#### 理由と原因の行

原因は4行目です。`if`のなかで付けた名前は、`end`までしか使えません。止まった7行目を見ても、間違いは見つかりません。

#### 直し方

`if`は値を返します。なかで名前を付けるのではなく、返ってきた値に外で名前を付けます。直した後のコードは、[after/01_undefined_variable.exs](after/01_undefined_variable.exs)です。

```elixir
count = 3
label = if count > 0, do: "#{count}票", else: "まだ票がない"
IO.puts(label)
```

実行すると、次のように表示されます。

```text
3票
```

#### 次に気をつけること

分岐の結果を使いたいときは、`名前 = if ...`か`名前 = case ...`から書き始めます。名前の打ち間違いでも同じエラーになるので、綴りも確かめます。

### 2. `MatchError`

直す前のコードは、[before/02_match_error.exs](before/02_match_error.exs)です。

```elixir
{:ok, text} = File.read("ない設定.txt")
IO.puts(text)
```

実行すると、次のように表示されます。

```text
** (MatchError) no match of right hand side value:

    {:error, :enoent}

    before/02_match_error.exs:1: (file)
```

#### 起きたこと

`=`の左の形に、右の値が合いませんでした。表示されている`{:error, :enoent}`は、右側にあった値です。`:enoent`は、ファイルがないという意味です。

#### 理由と原因の行

原因は1行目です。左に`{:ok, text}`と書いたので、「必ず読める」という前提になっています。

#### 直し方

ファイルがないことも起こりうるなら、`case`で2つの場合を書きます。直した後のコードは、[after/02_match_error.exs](after/02_match_error.exs)です。

```elixir
case File.read("ない設定.txt") do
  {:ok, text} -> IO.puts(text)
  {:error, reason} -> IO.puts("読めない: #{reason}")
end
```

実行すると、次のように表示されます。

```text
読めない: enoent
```

#### 次に気をつけること

`{:ok, 値} = ...`と書く前に、「失敗したら、ここで止まってよいか」を考えます。起動に必ず要る設定のように、止まってよい場面なら、そのままで構いません。

### 3. `CaseClauseError`

直す前のコードは、[before/03_case_clause_error.exs](before/03_case_clause_error.exs)です。

```elixir
text = "20歳"

case Integer.parse(text) do
  {age, ""} -> IO.puts("#{age}歳として受け付ける")
  :error -> IO.puts("数ではない")
end
```

実行すると、次のように表示されます。

```text
** (CaseClauseError) no case clause matching:

    {20, "歳"}

    before/03_case_clause_error.exs:3: (file)
```

#### 起きたこと

`case`のどの節にも合わない値が来ました。来たのは`{20, "歳"}`です。

#### 理由と原因の行

止まったのは3行目ですが、足りないのは、そのあとの節です。`Integer.parse/1`は、数の後ろに文字が残ると、その残りも返します。書いてあるのは、残りがない場合と、数がない場合の2つだけでした。

#### 直し方

残りがある場合の節を足します。直した後のコードは、[after/03_case_clause_error.exs](after/03_case_clause_error.exs)です。

```elixir
text = "20歳"

case Integer.parse(text) do
  {age, ""} -> IO.puts("#{age}歳として受け付ける")
  {_age, rest} -> IO.puts("余分な文字がある: #{rest}")
  :error -> IO.puts("数ではない")
end
```

実行すると、次のように表示されます。

```text
余分な文字がある: 歳
```

#### 次に気をつけること

表示された値を見て、「あってよい値か、おかしな値か」を先に決めます。おかしな値なら、節を足すのではなく、その値を作った場所を直します。よくわからないまま`_ ->`を足すと、間違いが隠れます。

### 4. `FunctionClauseError`

直す前のコードは、[before/04_function_clause_error.exs](before/04_function_clause_error.exs)です。

```elixir
defmodule Order do
  def total(price, count) when is_integer(price) do
    price * count
  end
end

# フォームから届いた値
params = %{"price" => "1200"}
IO.puts(Order.total(params["price"], 2))
```

実行すると、次のように表示されます。

```text
** (FunctionClauseError) no function clause matching in Order.total/2

    The following arguments were given to Order.total/2:

        # 1
        "1200"

        # 2
        2

    Order.total/2
    before/04_function_clause_error.exs:9: (file)
```

#### 起きたこと

`Order.total/2`の、どの節にも合わない引数で呼びました。引数は、番号を付けて1つずつ表示されます。

#### 理由と原因の行

1番目の引数`"1200"`が、文字列です。`when is_integer(price)`に合いません。原因は、フォームの値をそのまま渡した9行目です。

#### 直し方

外から届いた値を、入り口で整数に変えてから渡します。直した後のコードは、[after/04_function_clause_error.exs](after/04_function_clause_error.exs)です。

```elixir
defmodule Order do
  def total(price, count) when is_integer(price) do
    price * count
  end
end

# フォームから届いた値
params = %{"price" => "1200"}
price = String.to_integer(params["price"])
IO.puts(Order.total(price, 2))
```

実行すると、次のように表示されます。

```text
2400
```

#### 次に気をつけること

引数の順番、種類、ガードの条件の順に見比べます。関数の側を緩めて文字列も受け取るようにすると、同じ変換があちこちに散らばります。数でない文字が届く場合もあるなら、第7章のように`Integer.parse/1`を使います。

### 5. `UndefinedFunctionError`

直す前のコードは、[before/05_undefined_function_error.exs](before/05_undefined_function_error.exs)です。

```elixir
options = ["カレー", "寿司"]
IO.puts(Enum.length(options))
```

実行すると、次のように表示されます。

```text
** (UndefinedFunctionError) function Enum.length/1 is undefined or private
    (elixir 1.20.5) Enum.length(["カレー", "寿司"])
    before/05_undefined_function_error.exs:2: (file)
```

#### 起きたこと

`Enum.length/1`という関数はありません。`/1`は、引数が1つという意味です。

#### 理由と原因の行

原因は2行目です。リストの長さを返す`length/1`は、`Enum`ではなく、いつでも使える関数として用意されています。`Enum`で数えるなら`count/1`です。

#### 直し方

`Enum.count(options)`に直します。`length(options)`でも同じ結果です。直した後のコードは、[after/05_undefined_function_error.exs](after/05_undefined_function_error.exs)です。

```elixir
options = ["カレー", "寿司"]
IO.puts(Enum.count(options))
```

実行すると、次のように表示されます。

```text
2
```

#### 次に気をつけること

モジュール名、関数名、引数の数の順に確かめます。IExで`Enum.`まで打って`Tab`を押すと、ある関数の一覧が出ます。モジュールごと見つからないときは、`module ... is not available`と表示されます。

### 6. `BadMapError`

直す前のコードは、[before/06_bad_map_error.exs](before/06_bad_map_error.exs)です。

```elixir
polls = %{"昼食" => %{status: :open}}

poll = polls["夕食"]
IO.inspect(Map.put(poll, :status, :closed))
```

実行すると、次のように表示されます。

```text
** (BadMapError) expected a map, got:

    nil

    (stdlib 8.1.3) :maps.put(:status, :closed, nil)
    before/06_bad_map_error.exs:4: (file)
```

#### 起きたこと

マップが必要な場所に、`nil`が来ました。

#### 理由と原因の行

止まったのは4行目ですが、`nil`を作ったのは3行目です。`polls["夕食"]`は、キーがなければ`nil`を返します。

#### 直し方

ないことがありうるなら、`Map.fetch/2`で2つの場合に分けます。直した後のコードは、[after/06_bad_map_error.exs](after/06_bad_map_error.exs)です。

```elixir
polls = %{"昼食" => %{status: :open}}

case Map.fetch(polls, "夕食") do
  {:ok, poll} -> IO.inspect(Map.put(poll, :status, :closed))
  :error -> IO.puts("その投票はない")
end
```

実行すると、次のように表示されます。

```text
その投票はない
```

#### 次に気をつけること

`nil`で止まったら、止まった行ではなく、その`nil`を作った行までさかのぼります。角かっこで読んでいる場所が、最初の候補です。

### 7. `KeyError`

直す前のコードは、[before/07_key_error.exs](before/07_key_error.exs)です。

```elixir
# フォームから届いた値
params = %{"title" => "昼食"}
IO.puts(params.title)
```

実行すると、次のように表示されます。

```text
** (KeyError) key :title not found in:

    %{"title" => "昼食"}

    before/07_key_error.exs:3: (file)
```

#### 起きたこと

`:title`というキーがありません。下に表示されているのは、実際のマップの中身です。

#### 理由と原因の行

原因は3行目です。マップにあるのは、文字列の`"title"`です。`params.title`は、アトムの`:title`を探します。

#### 直し方

文字列のキーなので、`params["title"]`で読みます。直した後のコードは、[after/07_key_error.exs](after/07_key_error.exs)です。

```elixir
# フォームから届いた値
params = %{"title" => "昼食"}
IO.puts(params["title"])
```

実行すると、次のように表示されます。

```text
昼食
```

#### 次に気をつけること

表示されたマップと、探したキーを見比べます。`:title`と`"title"`の違いか、綴りの違いのどちらかがほとんどです。フォームやJSONのように外から来た値は、文字列のキーを持ちます。

### 8. `Protocol.UndefinedError`

直す前のコードは、[before/08_protocol_undefined_error.exs](before/08_protocol_undefined_error.exs)です。

```elixir
votes = %{"寿司" => 2}
IO.puts("結果: #{votes}")
```

実行すると、次のように表示されます。

```text
** (Protocol.UndefinedError) protocol String.Chars not implemented for Map

Got value:

    %{"寿司" => 2}

    (elixir 1.20.5) lib/string/chars.ex:7: String.Chars.impl_for!/1
    (elixir 1.20.5) lib/string/chars.ex:26: String.Chars.to_string/1
    before/08_protocol_undefined_error.exs:2: (file)
```

#### 起きたこと

`String.Chars`は、値を文字列に変える約束です。マップには、その変え方が決められていません。`Got value:`の下が、渡した値です。

#### 理由と原因の行

原因は2行目です。`#{}`は、なかの値を文字列に変えようとします。

#### 直し方

中身を確かめたいだけなら、`inspect/1`で表示用の文字列にします。直した後のコードは、[after/08_protocol_undefined_error.exs](after/08_protocol_undefined_error.exs)です。

```elixir
votes = %{"寿司" => 2}
IO.puts("結果: #{inspect(votes)}")
```

実行すると、次のように表示されます。

```text
結果: %{"寿司" => 2}
```

#### 次に気をつけること

最初の行の「どの約束が、どの型にないか」を読みます。`Enumerable`がないと言われたら、リストなどが必要な場所に、別の値を渡しています。

### 9. `GenServer.call`の時間切れ

直す前のコードは、[before/09_call_timeout.exs](before/09_call_timeout.exs)です。

```elixir
defmodule Prices do
  use GenServer

  @impl true
  def init(prices), do: {:ok, prices}

  @impl true
  def handle_call({:load, name}, _from, prices) do
    price = fetch(name)
    {:reply, price, Map.put(prices, name, price)}
  end

  # ほかのサービスに問い合わせるつもりの、遅い処理
  def fetch(_name) do
    Process.sleep(300)
    1200
  end
end

{:ok, pid} = GenServer.start_link(Prices, %{})
IO.puts(GenServer.call(pid, {:load, "寿司"}, 100))
```

実行すると、次のように表示されます。

```text
** (exit) exited in: GenServer.call(#PID<0.108.0>, {:load, "寿司"}, 100)
    ** (EXIT) time out
    (elixir 1.20.5) lib/gen_server.ex:1183: GenServer.call/3
    before/09_call_timeout.exs:21: (file)
```

#### 起きたこと

100ミリ秒待っても、サーバーから返事が来ませんでした。`time out`が、その印です。待つ時間を書かなければ、5秒で時間切れになります。

#### 理由と原因の行

止まったのは21行目ですが、時間がかかっているのは10行目です。サーバーが自分で遅い処理をしているので、その間は誰にも返事ができません。

#### 直し方

遅い処理をサーバーの外に出し、結果だけを渡します。直した後のコードは、[after/09_call_timeout.exs](after/09_call_timeout.exs)です。

```elixir
defmodule Prices do
  use GenServer

  @impl true
  def init(prices), do: {:ok, prices}

  @impl true
  def handle_call({:put, name, price}, _from, prices) do
    {:reply, :ok, Map.put(prices, name, price)}
  end

  # ほかのサービスに問い合わせるつもりの、遅い処理
  def fetch(_name) do
    Process.sleep(300)
    1200
  end
end

{:ok, pid} = GenServer.start_link(Prices, %{})

# 遅い処理は頼む側で済ませ、サーバーには結果だけを渡す
price = Prices.fetch("寿司")
:ok = GenServer.call(pid, {:put, "寿司", price}, 100)
IO.puts(price)
```

実行すると、次のように表示されます。

```text
1200
```

#### 次に気をつけること

待つ時間を延ばす前に、サーバーを待たせている処理を探します。時間切れになっても、頼んだ処理は取り消されません。やり直すときは、2回実行されても困らないかを考えます。

### 10. `GenServer.call`の`no process`

直す前のコードは、[before/10_call_noproc.exs](before/10_call_noproc.exs)です。

```elixir
defmodule Counter do
  use GenServer

  def start_link(count) do
    GenServer.start_link(__MODULE__, count, name: __MODULE__)
  end

  @impl true
  def init(count), do: {:ok, count}

  @impl true
  def handle_call(:value, _from, count), do: {:reply, count, count}
end

IO.puts(GenServer.call(Counter, :value))
```

実行すると、次のように表示されます。

```text
** (exit) exited in: GenServer.call(Counter, :value, 5000)
    ** (EXIT) no process: the process is not alive or there's no process currently associated with the given name, possibly because its application isn't started
    (elixir 1.20.5) lib/gen_server.ex:1176: GenServer.call/3
    before/10_call_noproc.exs:15: (file)
```

#### 起きたこと

`Counter`という名前のプロセスが、動いていません。

#### 理由と原因の行

モジュールは定義しましたが、起動していません。原因は、15行目より前に、起動する行がないことです。

#### 直し方

使う前に、監視役の下で起動します。直した後のコードは、[after/10_call_noproc.exs](after/10_call_noproc.exs)です。

```elixir
defmodule Counter do
  use GenServer

  def start_link(count) do
    GenServer.start_link(__MODULE__, count, name: __MODULE__)
  end

  @impl true
  def init(count), do: {:ok, count}

  @impl true
  def handle_call(:value, _from, count), do: {:reply, count, count}
end

{:ok, _sup} =
  Supervisor.start_link([{Counter, 0}], strategy: :one_for_one)

IO.puts(GenServer.call(Counter, :value))
```

実行すると、次のように表示されます。

```text
0
```

#### 次に気をつけること

起動を忘れたのか、起動したあとに終わったのかを分けて考えます。`Process.whereis(Counter)`が`nil`なら、いまは動いていません。プロジェクトなら、`application.ex`の一覧にあるか、使う側より先に並んでいるかを確かめます。

## エラーにならないもの

表示だけを見ていても、間違いに気づけません。「動いたのに、結果が違う」と思ったら、まずこの5件を疑ってください。

### 11. `for`のなかで足したのに、0のまま

直す前のコードは、[before/11_rebinding_in_for.exs](before/11_rebinding_in_for.exs)です。

```elixir
total = 0

for price <- [1200, 800] do
  total = total + price
end

IO.puts(total)
```

実行すると、次のように表示されます。

```text
warning: variable "total" is unused
0
```

#### 起きたこと

合計が2000にならず、0のままです。エラーにはならず、「使われていない」という警告だけが出ます。

#### 理由と原因の行

原因は4行目です。繰り返しのなかで付けた`total`は、外の`total`とは別の名前です。1回ごとに消えています。

#### 直し方

合計を返す関数を使います。直した後のコードは、[after/11_rebinding_in_for.exs](after/11_rebinding_in_for.exs)です。

```elixir
total = Enum.sum([1200, 800])
IO.puts(total)
```

実行すると、次のように表示されます。

```text
2000
```

#### 次に気をつけること

繰り返しの外の名前を変えようとしていたら、`Enum`に合う関数がないかを探します。なければ`Enum.reduce/3`です。`is unused`という警告は、この間違いの大事な手がかりになります。

### 12. 上限を超えたのに、通ってしまう

直す前のコードは、[before/12_nil_from_map.exs](before/12_nil_from_map.exs)です。

```elixir
# 設定ファイルから読んだ値。票の上限は10
settings = %{"limit" => 10}
votes = 50

if votes > settings[:limit] do
  IO.puts("上限を超えた")
else
  IO.puts("まだ投票できる")
end
```

実行すると、次のように表示されます。

```text
まだ投票できる
```

#### 起きたこと

上限が10で、票は50です。それなのに「まだ投票できる」と表示されました。警告も出ません。

#### 理由と原因の行

原因は5行目です。キーは文字列なので、`settings[:limit]`は`nil`です。Elixirでは種類の違う値も比べられ、数は、`nil`のようなアトムよりいつも小さいと決まっています。

#### 直し方

必ずあるはずのキーは、なければ止まる読み方にします。文字列のキーなら`Map.fetch!/2`です。直した後のコードは、[after/12_nil_from_map.exs](after/12_nil_from_map.exs)です。

```elixir
# 設定ファイルから読んだ値。票の上限は10
settings = %{"limit" => 10}
votes = 50

if votes > Map.fetch!(settings, "limit") do
  IO.puts("上限を超えた")
else
  IO.puts("まだ投票できる")
end
```

実行すると、次のように表示されます。

```text
上限を超えた
```

#### 次に気をつけること

比較の結果がおかしいときは、`IO.inspect/2`で両側の値を表示します。どちらかが`nil`なら、読み方を疑います。

### 13. 失敗したのに、成功の側へ進む

直す前のコードは、[before/13_error_is_truthy.exs](before/13_error_is_truthy.exs)です。

```elixir
if File.read("ない設定.txt") do
  IO.puts("設定を読めた")
else
  IO.puts("設定がない")
end
```

実行すると、次のように表示されます。

```text
設定を読めた
```

#### 起きたこと

ファイルはないのに「設定を読めた」と表示されました。

#### 理由と原因の行

原因は1行目です。`File.read/1`は、失敗すると`{:error, :enoent}`を返します。`if`で偽になるのは`false`と`nil`だけなので、このタプルは真です。

#### 直し方

`case`で、`{:ok, 値}`と`{:error, 理由}`に分けます。直した後のコードは、[after/13_error_is_truthy.exs](after/13_error_is_truthy.exs)です。

```elixir
case File.read("ない設定.txt") do
  {:ok, _text} -> IO.puts("設定を読めた")
  {:error, _reason} -> IO.puts("設定がない")
end
```

実行すると、次のように表示されます。

```text
設定がない
```

#### 次に気をつけること

`if`に渡してよいのは、真か偽を返す関数だけです。`File.exists?/1`のように、名前が`?`で終わるものが目印になります。

### 14. 日付の前後が逆になる

直す前のコードは、[before/14_comparing_dates.exs](before/14_comparing_dates.exs)です。

```elixir
today = ~D[2026-01-31]
closes_on = ~D[2026-02-01]

if today > closes_on do
  IO.puts("締め切りを過ぎた")
else
  IO.puts("受付中")
end
```

実行すると、次のように表示されます。

```text
締め切りを過ぎた
```

#### 起きたこと

1月31日が、2月1日より後だと判断されました。

#### 理由と原因の行

原因は4行目です。`>`は、日付の意味を知りません。構造体の中身を、決まった順に比べます。ここでは年や月より先に、日の31と1が比べられました。

#### 直し方

`Date`モジュールの関数で比べます。直した後のコードは、[after/14_comparing_dates.exs](after/14_comparing_dates.exs)です。

```elixir
today = ~D[2026-01-31]
closes_on = ~D[2026-02-01]

if Date.after?(today, closes_on) do
  IO.puts("締め切りを過ぎた")
else
  IO.puts("受付中")
end
```

実行すると、次のように表示されます。

```text
受付中
```

#### 次に気をつけること

日付、時刻、`Decimal`は、`<`や`>`で比べません。同じ月のなかでは正しく見えるので、月をまたぐ値でも試します。並べ替えるときは、`Enum.sort(dates, Date)`と書きます。

### 15. 送ったはずの返事が届かない

直す前のコードは、[before/15_self_in_spawn.exs](before/15_self_in_spawn.exs)です。

```elixir
spawn(fn -> send(self(), {:result, 3}) end)

receive do
  {:result, count} -> IO.puts("#{count}票")
after
  100 -> IO.puts("返事が来ない")
end
```

実行すると、次のように表示されます。

```text
返事が来ない
```

#### 起きたこと

「3票」と表示されるはずが、返事が来ませんでした。

#### 理由と原因の行

原因は1行目です。`self()`は、その行を実行しているプロセスの宛先を返します。`fn`のなかを実行するのは新しいプロセスなので、自分で自分に送っています。

#### 直し方

新しいプロセスを起動する前に、自分の宛先を変数に入れておきます。直した後のコードは、[after/15_self_in_spawn.exs](after/15_self_in_spawn.exs)です。

```elixir
parent = self()
spawn(fn -> send(parent, {:result, 3}) end)

receive do
  {:result, count} -> IO.puts("#{count}票")
after
  100 -> IO.puts("返事が来ない")
end
```

実行すると、次のように表示されます。

```text
3票
```

#### 次に気をつけること

`spawn`や`Task.async`に渡す`fn`を見たら、「この行は、どのプロセスで動くか」を1行ずつ考えます。

## それでも解けないとき

[AIメンターの指示書](../../mentor/README.md)を使うと、読んでいる章に合わせて、順番に考えるのを手伝ってもらえます。
尋ねるときは、エラーの表示を省略せずに貼り付け、「こうなると思った」という予想も書き添えてください。
