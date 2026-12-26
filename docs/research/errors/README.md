# エラー図鑑

学び始めに出会いやすいエラーと警告を、実際に起こして集めました。全部で41件です。表示はElixir 1.20.5のものです。

このファイルは`collect.exs`から作っています。直すときは`collect.exs`を編集し、`elixir collect.exs --write`を実行します。

## 読む順番

1. **丸かっこの中の名前**で種類を知る（`MatchError`、`KeyError`など）
2. **続く説明**で、実際の値を見る。多くの場合、合わなかった値がそのまま表示される
3. **自分のファイル名と行番号**がある最初の行を探す。ライブラリの中の行から読み始めない
4. 警告も読む。Elixir 1.20では、実行すると必ず失敗する箇所を警告で知らせることがある

## コンパイルのエラー

### 変数が見つからない（3章）

```elixir
defmodule Sample do
  def run, do: totl + 1
end
```

```
error: undefined variable "totl"
```

- 読み方: 名前の打ち間違いか、別の関数や`if`の中で束縛した変数を使っている。
- 直し方: 束縛した場所と綴りを確かめる。`if`の中の値は、`if`の結果として受け取る。

### else if と書いた（3章）

```elixir
defmodule Sample do
  def run(n) do
    if n > 10 do
      "大"
    else if n > 5 do
      "中"
    else
      "小"
    end
  end
end
```

```
** (TokenMissingError) token missing on sample.ex:11:4:
    error: missing terminator: end
    hint: it looks like the "do" on line 3 does not have a matching "end"
    │
  1 │ defmodule Sample do
    │                  └ unclosed delimiter
 ...
 11 │ end
    │    └ missing closing delimiter (expected "end")
    │
    └─ sample.ex:11:4
```

- 読み方: `else if`という構文はない。`else`の中に新しい`if`が始まったと解釈され、`end`が足りなくなる。
- 直し方: `cond`を使うか、関数の節に分ける。

### 関数が見つからない（4章）

```elixir
defmodule Sample do
  def run, do: doble(2)
  def double(n), do: n * 2
end
```

```
error: undefined function doble/1 (expected Sample to define such a function or for it to be imported, but none are available)
```

- 読み方: 同じモジュールにも、取り込んだモジュールにも、その名前の関数がない。
- 直し方: 綴りと、`/`のあとの引数の数を確かめる。

### モジュールの外で def を書いた（4章）

```elixir
def hello, do: "こんにちは"
```

```
** (ArgumentError) cannot invoke def/2 outside module
```

- 読み方: `def`はモジュールの中でしか使えない。IExで試すときに起こりやすい。
- 直し方: `defmodule`で囲むか、`fn`で無名関数にする。

### ガードで自作の関数を使った（4章）

```elixir
defmodule Sample do
  def adult?(age), do: age >= 18
  def label(age) when adult?(age), do: "大人"
end
```

```
error: cannot find or invoke local adult?/1 inside a guard. Only macros can be invoked inside a guard and they must be defined before their invocation. Called as: adult?(age)
```

- 読み方: ガードには、決められた関数しか書けない。
- 直し方: `when age >= 18`と条件を直接書くか、`defguard`で名前を付ける。

### 構造体に無い項目を書いた（6章）

```elixir
defmodule Sample.Poll do
  defstruct [:title]
end

defmodule Sample do
  def new, do: %Sample.Poll{titel: "昼食"}
end
```

```
** (KeyError) key :titel not found
```

- 読み方: 構造体の項目は決まっているので、打ち間違いはコンパイルのときに見つかる。
- 直し方: 項目名を直す。普通のマップでは見つからない間違いである。

### 必須の項目を渡していない（6章）

```elixir
defmodule Sample.Poll do
  @enforce_keys [:title]
  defstruct [:title, votes: %{}]
end

defmodule Sample do
  def new, do: %Sample.Poll{votes: %{}}
end
```

```
** (ArgumentError) the following keys must also be given when building struct Sample.Poll: [:title]
```

- 読み方: `@enforce_keys`に書いた項目が、`%Poll{}`の中にない。
- 直し方: 項目を渡す。値を作る場所は、`new/1`のような関数にまとめる。

### パイプの先が関数の呼び出しではない（4章）

```elixir
defmodule Sample do
  def run(n), do: n |> fn x -> x * 2 end
end
```

```
** (ArgumentError) cannot pipe n into an anonymous function without calling the function; use Kernel.then/2 instead or define the anonymous function as a regular private function
```

- 読み方: `|>`の右には、関数の呼び出しを書く必要がある。
- 直し方: `then(fn x -> x * 2 end)`を使う。

## コンパイルの警告

### 外側の変数を更新したつもり（3章）

```elixir
defmodule Sample do
  def run(open) do
    label = "終了"

    if open do
      label = "受付中"
    end

    label
  end
end
```

```
warning: variable "label" is unused (there is a variable with the same name in the context, use the pin operator (^) to match on it or prefix this variable with underscore if it is not meant to be used)
```

- 読み方: `if`の中の`label`は別の束縛で、どこからも使われていない。
- 直し方: `label = if open, do: "受付中", else: "終了"`のように、結果を受け取る。

### 届かない節がある（4章）

```elixir
defmodule Sample do
  def kind(_), do: "その他"
  def kind(0), do: "ゼロ"
end
```

```
warning: this clause for kind/1 cannot match because a previous clause at line 2 always matches

warning: the following clause is redundant:

    def kind(0)

it has type:

    integer()

previous clauses have already matched on the following types:

    term()
```

- 読み方: 上の節が何にでも合うので、下の節は選ばれない。
- 直し方: 条件が狭い節を先に書く。

### 型が合わない（15章）

```elixir
defmodule Sample do
  def run, do: add("1", 2)
  defp add(a, b) when is_integer(a), do: a + b
end
```

```
warning: incompatible types given to add/2:

    add("1", 2)

given types:

    -binary()-, integer()

but expected one of:

    integer(), float() or integer()
```

- 読み方: 渡した型と、関数が受け取れる型が並べて表示される。
- 直し方: 呼び出す側か、関数の節を直す。

### コールバックを実装していない（10章）

```elixir
defmodule Sample do
  use GenServer
end
```

```
warning: function init/1 required by behaviour GenServer is not implemented (in module Sample).

We will inject a default implementation for now:

    def init(init_arg) do
      {:ok, init_arg}
    end

You can copy the implementation above or define your own that converts the arguments given to GenServer.start_link/3 to the server state.
```

- 読み方: `init/1`は、必ず自分で書く必要がある。
- 直し方: `@impl true`を付けて`init/1`を書く。

### 存在しない関数を呼んだ（4章）

```elixir
defmodule Sample do
  def run, do: String.upercase("a")
end
```

```
warning: String.upercase/1 is undefined or private. Did you mean:

    * upcase/1
    * upcase/2
```

- 読み方: 別のモジュールの関数がないときは警告になり、実行するとエラーになる。
- 直し方: 候補（Did you mean）を確かめる。

## 実行時のエラー

### = の左右が合わない（3章）

```elixir
{:ok, value} = File.read("無い.txt")
```

```
** (MatchError) no match of right hand side value:

    {:error, :enoent}
```

- 読み方: 右側の値が、そのまま表示される。何が返ったかがわかる。
- 直し方: 失敗もありうるなら`case`や`with`で分ける。

### case のどの節にも合わない（3章）

```elixir
case {:error, :timeout} do
  {:ok, value} -> value
  {:error, :not_found} -> nil
end
```

```
** (CaseClauseError) no case clause matching:

    {:error, :timeout}
```

- 読み方: 合わなかった値が表示される。
- 直し方: その値に合う節を足す。何でも受ける節を安易に足さない。

### 関数のどの節にも合わない（4章）

```elixir
String.length(123)
```

```
** (FunctionClauseError) no function clause matching in String.length/1

The following arguments were given to String.length/1:

    # 1
    123

Attempted function clauses (showing 1 out of 1):

    def length(string) when -is_binary(string)-
```

- 読み方: 渡した引数と、試した節が表示される。合わなかった部分には印が付く。
- 直し方: 呼び出す側が渡した値を、さかのぼって確かめる。

### 関数がない（打ち間違い）（4章）

```elixir
String.upcas("a")
```

```
** (UndefinedFunctionError) function String.upcas/1 is undefined or private. Did you mean:

    * upcase/1
    * upcase/2
```

- 読み方: 名前が近い関数が、候補として表示される。
- 直し方: 綴りと引数の数を確かめる。

### モジュールがない（4章）

```elixir
Sting.upcase("a")
```

```
** (UndefinedFunctionError) function Sting.upcase/1 is undefined (module Sting is not available). Make sure the module name is correct and has been specified in full (or that an alias has been defined)
```

- 読み方: `module Sting is not available`が手がかり。関数ではなく、モジュールが見つからない。
- 直し方: 綴り、`alias`、依存ライブラリの追加を確かめる。

### nil から項目を読んだ（6章）

```elixir
user = Enum.find([], fn _ -> true end)
user.name
```

```
** (BadMapError) expected a map, got:

    nil
```

- 読み方: マップを期待したが`nil`だった、という意味。Javaの`NullPointerException`にあたる。`user.name()`とかっこを付けた場合は、`function nil.name/0 is undefined`と表示される。
- 直し方: `nil`になった場所で、`{:error, :not_found}`などに変える。

### 無いキーを点で読んだ（6章）

```elixir
poll = Map.new(title: "昼食"); poll.titel
```

```
** (KeyError) key :titel not found in:

    %{title: "昼食"}

Did you mean:

    * :title
```

- 読み方: あるキーの一覧や、近い名前が表示される。
- 直し方: 綴りと、キーがアトムか文字列かを確かめる。

### 構造体を [] で読んだ（6章）

```elixir
date = ~D[2026-01-01]; Access.get(date, :year)
```

```
** (UndefinedFunctionError) function Date.fetch/2 is undefined (Date does not implement the Access behaviour

You can use the "struct.field" syntax to access struct fields. You can also use Access.key!/1 to access struct fields dynamically inside get_in/put_in/update_in). Make sure the module name is correct and has been specified in full (or that an alias has been defined)
```

- 読み方: `fetch/2`がないという表示になるので、原因がわかりにくい。
- 直し方: `date.year`と点で読む。

### 数ではない値を計算した（3章）

```elixir
Enum.reduce(["1", 2], 0, fn n, sum -> n + sum end)
```

```
** (ArithmeticError) bad argument in arithmetic expression: "1" + 0
```

- 読み方: `bad argument in arithmetic expression`は、計算できない型があるという意味。
- 直し方: 文字列は、受け取った場所で数に変換する。

### 数に変換できない（3章）

```elixir
String.to_integer("12票")
```

```
** (ArgumentError) errors were found at the given arguments:

  * 1st argument: not a textual representation of an integer
```

- 読み方: `not a textual representation of an integer`は、数の表記ではないという意味。
- 直し方: 利用者の入力には`Integer.parse/1`を使う。

### 文字列でない値をつなげた（3章）

```elixir
"合計: " <> Function.identity(3)
```

```
** (ArgumentError) errors were found at the given arguments:

  * 1st argument: not a bitstring
```

- 読み方: `<>`は、文字列どうしだけをつなげる。
- 直し方: `"合計: #{3}"`と埋め込むか、`to_string/1`で変換する。

### 埋め込めない値を埋め込んだ（8章）

```elixir
votes = %{a: 1}; "結果: #{votes}"
```

```
** (Protocol.UndefinedError) protocol String.Chars not implemented for Map

Got value:

    %{a: 1}
```

- 読み方: マップやタプルは、文字列に変える決まりがない。
- 直し方: 調べるときは`inspect(votes)`を使う。

### nil を繰り返そうとした（5章）

```elixir
Enum.map(Function.identity(nil), &(&1 + 1))
```

```
** (Protocol.UndefinedError) protocol Enumerable not implemented for Atom

Got value:

    nil
```

- 読み方: `Enumerable not implemented`は、繰り返せない値という意味。最後の`Got value`を見る。
- 直し方: `nil`を返した関数をさかのぼって探す。

### 無名関数の引数の数が違う（4章）

```elixir
Enum.map([1], fn a, b -> a + b end)
```

```
** (BadArityError) #Function<...> with arity 2 called with 1 argument (1)
```

- 読み方: 関数が受け取る数と、渡された数が表示される。
- 直し方: `map`は1つ、`reduce`は2つなど、受け取る数を確かめる。

### 関数でない値を呼んだ（4章）

```elixir
f = Function.identity(3); f.(1)
```

```
** (BadFunctionError) expected a function, got: 3
```

- 読み方: `f.()`の`f`が、関数ではなかった。
- 直し方: 変数の中身を`inspect`で確かめる。

### 空のリストの先頭を読んだ（5章）

```elixir
hd(Function.identity([]))
```

```
** (ArgumentError) errors were found at the given arguments:

  * 1st argument: not a nonempty list
```

- 読み方: Erlang由来の関数なので、表示がそっけない。
- 直し方: `List.first/1`か、`[first | _]`のパターンを使う。

### 空の集まりの最大値（5章）

```elixir
Enum.max([])
```

```
** (Enum.EmptyError) empty error
```

- 読み方: 空だと、答えが決まらない。
- 直し方: `Enum.max(list, fn -> 0 end)`のように、空のときの値を渡す。

### cond がすべて偽（3章）

```elixir
n = Function.identity(1); cond do n > 5 -> "大" end
```

```
** (CondClauseError) no cond clause evaluated to a truthy value
```

- 読み方: `cond`は、どれも真にならないとエラーになる。
- 直し方: 最後に`true ->`の節を置く。

### and に真偽値以外を渡した（3章）

```elixir
Function.identity(nil) and true
```

```
** (BadBooleanError) expected a boolean on left-side of "and", got:

    nil
```

- 読み方: `and`、`or`、`not`は、真偽値だけを受け取る。
- 直し方: `nil`もありうるなら`&&`や`||`を使う。

## プロセスとOTPのエラー

使うGenServer

```elixir
defmodule Sample.Server do
  use GenServer
  def init(:bad), do: {:oops, 1}
  def init(n), do: {:ok, n}
  def handle_call(:slow, _, n), do: Process.sleep(200) && {:reply, n, n}
  def handle_call(:get, _, n), do: {:reply, n, n}
end
```

### 起動していないGenServerを呼んだ（10章）

```elixir
GenServer.call(NoServer, :get)
```

```
** (exit) exited in: GenServer.call(NoServer, :get, 5000)
    ** (EXIT) no process: the process is not alive or there's no process currently associated with the given name, possibly because its application isn't started
```

- 読み方: `no process`は、その名前のプロセスがいないという意味。
- 直し方: 監視ツリーに加えたか、名前が合っているかを確かめる。

### 時間内に返事がない（10章）

```elixir
{:ok, pid} = GenServer.start(Sample.Server, 0)
GenServer.call(pid, :slow, 50)
```

```
** (exit) exited in: GenServer.call(#PID<0.100.0>, :slow, 50)
    ** (EXIT) time out
```

- 読み方: `time out`は、待つのをやめたという意味。相手の処理は続いている。
- 直し方: 相手の処理を短くする。待つ時間を延ばすのは、原因を調べてからにする。

### 知らない依頼を送った（10章）

```elixir
{:ok, pid} = GenServer.start(Sample.Server, 0)
GenServer.call(pid, :typo)
```

```
** (exit) exited in: GenServer.call(#PID<0.100.0>, :typo, 5000)
    ** (EXIT) an exception was raised:
        ** (FunctionClauseError) no function clause matching in Sample.Server.handle_call/3
            nofile:5: Sample.Server.handle_call(:typo, {#PID<0.100.0>, [:alias | #Reference<...>]}, 0)
            (stdlib 7.0) gen_server.erl:2470: :gen_server.try_handle_call/4
            (stdlib 7.0) gen_server.erl:2499: :gen_server.handle_msg/3
            (stdlib 7.0) proc_lib.erl:333: :proc_lib.init_p_do_apply/3
```

- 読み方: 落ちたのはGenServerのほう。返事を待っていた側にも、その理由が伝わる。
- 直し方: `handle_call/3`の節を足す。先頭の`exited in`より、続きの理由を読む。

### 同じ名前で2回起動した（10章）

```elixir
{:ok, _} = GenServer.start(Sample.Server, 0, name: Sample.Twice)
{:ok, _} = GenServer.start(Sample.Server, 0, name: Sample.Twice)
```

```
** (MatchError) no match of right hand side value:

    {:error, {:already_started, #PID<0.100.0>}}
```

- 読み方: `already_started`と、すでに動いているpidが返る。
- 直し方: 監視ツリーで起動済みのものを、手でも起動していないかを確かめる。

### init の戻り値が違う（10章）

```elixir
{:ok, _} = GenServer.start(Sample.Server, :bad)
```

```
** (MatchError) no match of right hand side value:

    {:error, {:bad_return_value, {:oops, 1}}}
```

- 読み方: `bad_return_value`は、決められた形の値を返していないという意味。
- 直し方: `{:ok, 状態}`などの形で返す。

### 登録されていない名前に送った（9章）

```elixir
send(:nobody, :hello)
```

```
** (ArgumentError) errors were found at the given arguments:

  * 1st argument: invalid destination
```

- 読み方: pidなら、いない相手でもエラーにならない。名前だとエラーになる。
- 直し方: 起動と登録が済んでいるかを確かめる。

### 子にできないモジュールを渡した（11章）

```elixir
Supervisor.start_link([String], strategy: :one_for_one)
```

```
** (ArgumentError) The module String was given as a child to a supervisor
but it does not implement child_spec/1.

If you own the given module, please define a child_spec/1 function
that receives an argument and returns a child specification as a map.
For example:

    def child_spec(opts) do
      %{
        id: __MODULE__,
        start: {__MODULE__, :start_link, [opts]},
        type: :worker,
        restart: :permanent,
        shutdown: 500
      }
    end

Note that "use Agent", "use GenServer" and so on automatically define
this function for you.

However, if you don't own the given module and it doesn't implement
child_spec/1, instead of passing the module name directly as a supervisor
child, you will have to pass a child specification as a map:

    %{
      id: String,
      start: {String, :start_link, [arg1, arg2]}
    }

See the Supervisor documentation for more information
```

- 読み方: `child_spec/1`がないモジュールは、そのままでは子にできない。
- 直し方: `use GenServer`などがあるかを確かめる。

### ほかのプロセスのTaskを待った（13章）

```elixir
task = Task.async(fn -> 1 end)
Task.await(%{task | owner: spawn(fn -> :ok end)})
```

```
** (ArgumentError) task %Task{mfa: {:erlang, :apply, 2}, owner: #PID<0.100.0>, pid: #PID<0.100.0>, ref: #Reference<...>} must be queried from the owner but was queried from #PID<0.100.0>
```

- 読み方: Taskの結果は、頼んだプロセスだけが受け取れる。
- 直し方: `async`と`await`を、同じプロセスで呼ぶ。

### 無くなったETSの表を読んだ（13章）

```elixir
:ets.lookup(:no_table, :key)
```

```
** (ArgumentError) errors were found at the given arguments:

  * 1st argument: the table identifier does not refer to an existing ETS table
```

- 読み方: `the table identifier does not refer to an existing ETS table`を見る。
- 直し方: 表を作ったプロセスが終わっていないかを確かめる。
