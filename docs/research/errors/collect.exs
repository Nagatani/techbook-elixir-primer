# エラー図鑑の元データ。実際にエラーを起こし、表示を集める。
#
#   elixir collect.exs           集めた結果を確かめる
#   elixir collect.exs --write   README.md を作り直す
#
# 型の警告は1.20で増えたので、1.20以降で実行する。
#
# 1件は {題名, コード, 読み方, 直し方, 章}。

compile = [
  {"変数が見つからない",
   """
   defmodule Sample do
     def run, do: totl + 1
   end
   """, "名前の打ち間違いか、別の関数や`if`の中で束縛した変数を使っている。",
   "束縛した場所と綴りを確かめる。`if`の中の値は、`if`の結果として受け取る。", 3},
  {"else if と書いた",
   """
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
   """, "`else if`という構文はない。`else`の中に新しい`if`が始まったと解釈され、`end`が足りなくなる。",
   "`cond`を使うか、関数の節に分ける。", 3},
  {"関数が見つからない",
   """
   defmodule Sample do
     def run, do: doble(2)
     def double(n), do: n * 2
   end
   """, "同じモジュールにも、取り込んだモジュールにも、その名前の関数がない。", "綴りと、`/`のあとの引数の数を確かめる。",
   4},
  {"モジュールの外で def を書いた",
   """
   def hello, do: "こんにちは"
   """, "`def`はモジュールの中でしか使えない。IExで試すときに起こりやすい。",
   "`defmodule`で囲むか、`fn`で無名関数にする。", 4},
  {"ガードで自作の関数を使った",
   """
   defmodule Sample do
     def adult?(age), do: age >= 18
     def label(age) when adult?(age), do: "大人"
   end
   """, "ガードには、決められた関数しか書けない。",
   "`when age >= 18`と条件を直接書くか、`defguard`で名前を付ける。", 4},
  {"構造体に無い項目を書いた",
   """
   defmodule Sample.Poll do
     defstruct [:title]
   end

   defmodule Sample do
     def new, do: %Sample.Poll{titel: "昼食"}
   end
   """, "構造体の項目は決まっているので、打ち間違いはコンパイルのときに見つかる。",
   "項目名を直す。普通のマップでは見つからない間違いである。", 6},
  {"必須の項目を渡していない",
   """
   defmodule Sample.Poll do
     @enforce_keys [:title]
     defstruct [:title, votes: %{}]
   end

   defmodule Sample do
     def new, do: %Sample.Poll{votes: %{}}
   end
   """, "`@enforce_keys`に書いた項目が、`%Poll{}`の中にない。",
   "項目を渡す。値を作る場所は、`new/1`のような関数にまとめる。", 6},
  {"パイプの先が関数の呼び出しではない",
   """
   defmodule Sample do
     def run(n), do: n |> fn x -> x * 2 end
   end
   """, "`|>`の右には、関数の呼び出しを書く必要がある。", "`then(fn x -> x * 2 end)`を使う。", 4}
]

warnings = [
  {"外側の変数を更新したつもり",
   """
   defmodule Sample do
     def run(open) do
       label = "終了"

       if open do
         label = "受付中"
       end

       label
     end
   end
   """, "`if`の中の`label`は別の束縛で、どこからも使われていない。",
   "`label = if open, do: \"受付中\", else: \"終了\"`のように、結果を受け取る。", 3},
  {"届かない節がある",
   """
   defmodule Sample do
     def kind(_), do: "その他"
     def kind(0), do: "ゼロ"
   end
   """, "上の節が何にでも合うので、下の節は選ばれない。", "条件が狭い節を先に書く。", 4},
  {"型が合わない",
   """
   defmodule Sample do
     def run, do: add("1", 2)
     defp add(a, b) when is_integer(a), do: a + b
   end
   """, "渡した型と、関数が受け取れる型が並べて表示される。", "呼び出す側か、関数の節を直す。", 15},
  {"コールバックを実装していない",
   """
   defmodule Sample do
     use GenServer
   end
   """, "`init/1`は、必ず自分で書く必要がある。", "`@impl true`を付けて`init/1`を書く。", 10},
  {"存在しない関数を呼んだ",
   """
   defmodule Sample do
     def run, do: String.upercase("a")
   end
   """, "別のモジュールの関数がないときは警告になり、実行するとエラーになる。", "候補（Did you mean）を確かめる。",
   4}
]

runtime = [
  {"= の左右が合わない", ~S|{:ok, value} = File.read("無い.txt")|,
   "右側の値が、そのまま表示される。何が返ったかがわかる。", "失敗もありうるなら`case`や`with`で分ける。", 3},
  {"case のどの節にも合わない",
   """
   case {:error, :timeout} do
     {:ok, value} -> value
     {:error, :not_found} -> nil
   end
   """, "合わなかった値が表示される。", "その値に合う節を足す。何でも受ける節を安易に足さない。", 3},
  {"関数のどの節にも合わない", ~S|String.length(123)|,
   "渡した引数と、試した節が表示される。合わなかった部分には印が付く。", "呼び出す側が渡した値を、さかのぼって確かめる。", 4},
  {"関数がない（打ち間違い）", ~S|String.upcas("a")|, "名前が近い関数が、候補として表示される。",
   "綴りと引数の数を確かめる。", 4},
  {"モジュールがない", ~S|Sting.upcase("a")|,
   "`module Sting is not available`が手がかり。関数ではなく、モジュールが見つからない。",
   "綴り、`alias`、依存ライブラリの追加を確かめる。", 4},
  {"nil から項目を読んだ",
   """
   user = Enum.find([], fn _ -> true end)
   user.name
   """,
   "マップを期待したが`nil`だった、という意味。Javaの`NullPointerException`にあたる。`user.name()`とかっこを付けた場合は、`function nil.name/0 is undefined`と表示される。",
   "`nil`になった場所で、`{:error, :not_found}`などに変える。", 6},
  {"無いキーを点で読んだ", ~S|poll = Map.new(title: "昼食"); poll.titel|,
   "あるキーの一覧や、近い名前が表示される。", "綴りと、キーがアトムか文字列かを確かめる。", 6},
  {"構造体を [] で読んだ", ~S|date = ~D[2026-01-01]; Access.get(date, :year)|,
   "`fetch/2`がないという表示になるので、原因がわかりにくい。", "`date.year`と点で読む。", 6},
  {"数ではない値を計算した", ~S|Enum.reduce(["1", 2], 0, fn n, sum -> n + sum end)|,
   "`bad argument in arithmetic expression`は、計算できない型があるという意味。",
   "文字列は、受け取った場所で数に変換する。", 3},
  {"数に変換できない", ~S|String.to_integer("12票")|,
   "`not a textual representation of an integer`は、数の表記ではないという意味。",
   "利用者の入力には`Integer.parse/1`を使う。", 3},
  {"文字列でない値をつなげた", ~S|"合計: " <> Function.identity(3)|,
   "`<>`は、文字列どうしだけをつなげる。", "`\"合計: \#{3}\"`と埋め込むか、`to_string/1`で変換する。",
   3},
  {"埋め込めない値を埋め込んだ", ~S|votes = %{a: 1}; "結果: #{votes}"|,
   "マップやタプルは、文字列に変える決まりがない。", "調べるときは`inspect(votes)`を使う。", 8},
  {"nil を繰り返そうとした", ~S|Enum.map(Function.identity(nil), &(&1 + 1))|,
   "`Enumerable not implemented`は、繰り返せない値という意味。最後の`Got value`を見る。",
   "`nil`を返した関数をさかのぼって探す。", 5},
  {"無名関数の引数の数が違う", ~S|Enum.map([1], fn a, b -> a + b end)|,
   "関数が受け取る数と、渡された数が表示される。", "`map`は1つ、`reduce`は2つなど、受け取る数を確かめる。", 4},
  {"関数でない値を呼んだ", ~S|f = Function.identity(3); f.(1)|,
   "`f.()`の`f`が、関数ではなかった。", "変数の中身を`inspect`で確かめる。", 4},
  {"空のリストの先頭を読んだ", ~S|hd(Function.identity([]))|,
   "Erlang由来の関数なので、表示がそっけない。", "`List.first/1`か、`[first \| _]`のパターンを使う。",
   5},
  {"空の集まりの最大値", ~S|Enum.max([])|, "空だと、答えが決まらない。",
   "`Enum.max(list, fn -> 0 end)`のように、空のときの値を渡す。", 5},
  {"cond がすべて偽", ~S|n = Function.identity(1); cond do n > 5 -> "大" end|,
   "`cond`は、どれも真にならないとエラーになる。", "最後に`true ->`の節を置く。", 3},
  {"and に真偽値以外を渡した", ~S|Function.identity(nil) and true|,
   "`and`、`or`、`not`は、真偽値だけを受け取る。", "`nil`もありうるなら`&&`や`\|\|`を使う。", 3}
]

server = ~S"""
defmodule Sample.Server do
  use GenServer
  def init(:bad), do: {:oops, 1}
  def init(n), do: {:ok, n}
  def handle_call(:slow, _, n), do: Process.sleep(200) && {:reply, n, n}
  def handle_call(:get, _, n), do: {:reply, n, n}
end
"""

process = [
  {"起動していないGenServerを呼んだ", ~S|GenServer.call(NoServer, :get)|,
   "`no process`は、その名前のプロセスがいないという意味。", "監視ツリーに加えたか、名前が合っているかを確かめる。",
   10},
  {"時間内に返事がない",
   ~S"""
   {:ok, pid} = GenServer.start(Sample.Server, 0)
   GenServer.call(pid, :slow, 50)
   """, "`time out`は、待つのをやめたという意味。相手の処理は続いている。",
   "相手の処理を短くする。待つ時間を延ばすのは、原因を調べてからにする。", 10},
  {"知らない依頼を送った",
   ~S"""
   {:ok, pid} = GenServer.start(Sample.Server, 0)
   GenServer.call(pid, :typo)
   """, "落ちたのはGenServerのほう。返事を待っていた側にも、その理由が伝わる。",
   "`handle_call/3`の節を足す。先頭の`exited in`より、続きの理由を読む。", 10},
  {"同じ名前で2回起動した",
   ~S"""
   {:ok, _} = GenServer.start(Sample.Server, 0, name: Sample.Twice)
   {:ok, _} = GenServer.start(Sample.Server, 0, name: Sample.Twice)
   """, "`already_started`と、すでに動いているpidが返る。",
   "監視ツリーで起動済みのものを、手でも起動していないかを確かめる。", 10},
  {"init の戻り値が違う", ~S|{:ok, _} = GenServer.start(Sample.Server, :bad)|,
   "`bad_return_value`は、決められた形の値を返していないという意味。", "`{:ok, 状態}`などの形で返す。",
   10},
  {"登録されていない名前に送った", ~S|send(:nobody, :hello)|,
   "pidなら、いない相手でもエラーにならない。名前だとエラーになる。", "起動と登録が済んでいるかを確かめる。", 9},
  {"子にできないモジュールを渡した",
   ~S|Supervisor.start_link([String], strategy: :one_for_one)|,
   "`child_spec/1`がないモジュールは、そのままでは子にできない。",
   "`use GenServer`などがあるかを確かめる。", 11},
  {"ほかのプロセスのTaskを待った",
   ~S"""
   task = Task.async(fn -> 1 end)
   Task.await(%{task | owner: spawn(fn -> :ok end)})
   """, "Taskの結果は、頼んだプロセスだけが受け取れる。", "`async`と`await`を、同じプロセスで呼ぶ。", 13},
  {"無くなったETSの表を読んだ", ~S|:ets.lookup(:no_table, :key)|,
   "`the table identifier does not refer to an existing ETS table`を見る。",
   "表を作ったプロセスが終わっていないかを確かめる。", 13}
]

defmodule Collect do
  # コンパイルのエラーと警告を集める
  def diagnose(code) do
    {_, notices} =
      Code.with_diagnostics(fn ->
        try do
          Code.compile_string(code, "sample.ex")
        rescue
          e -> e
        end
      end)

    case notices do
      # 構文エラーは、例外の説明に入っている
      [] ->
        syntax(code)

      _ ->
        Enum.map_join(notices, "\n\n", &"#{&1.severity}: #{&1.message}")
    end
  end

  defp syntax(code) do
    Code.compile_string(code, "sample.ex")
    nil
  rescue
    e -> "** (#{inspect(e.__struct__)}) #{Exception.message(e)}"
  end

  # 実行時のエラーを、別のプロセスで起こして集める
  def run(code) do
    parent = self()

    {pid, ref} =
      spawn_monitor(fn -> send(parent, {:result, attempt(code)}) end)

    receive do
      {:result, text} -> text
      {:DOWN, ^ref, _, ^pid, reason} -> "** (EXIT) #{inspect(reason)}"
    end
  end

  defp attempt(code) do
    {_, _notices} =
      Code.with_diagnostics(fn -> Code.eval_string(code) end)

    nil
  rescue
    e ->
      {e, _stack} = Exception.blame(:error, e, __STACKTRACE__)
      "** (#{inspect(e.__struct__)}) #{Exception.message(e)}"
  catch
    kind, reason -> Exception.format_banner(kind, reason)
  end

  # pidなどは毎回変わるので、決まった表記に直す
  def tidy(text) do
    text
    |> String.replace(~r/#PID<[^>]*>/, "#PID<0.100.0>")
    |> String.replace(~r/#Reference<[^>]*>/, "#Reference<...>")
    |> String.replace(~r/#Function<[^>]*>/, "#Function<...>")
    |> String.replace(~r/\e\[\d+m/, "")
    |> String.split("\n")
    |> Enum.map_join("\n", &String.trim_trailing/1)
    |> String.trim()
  end

  def section({title, code, read, fix, chapter}, collect) do
    text = collect.(code)
    if text == nil, do: raise("エラーにならなかった: #{title}")

    """
    ### #{title}（#{chapter}章）

    ```elixir
    #{String.trim(code)}
    ```

    ```
    #{tidy(text)}
    ```

    - 読み方: #{read}
    - 直し方: #{fix}
    """
  end
end

if Version.match?(System.version(), "< 1.20.0") do
  IO.puts("エラー図鑑: Elixir 1.20以降が必要なので、省略した")
  System.halt(0)
end

Logger.configure(level: :none)
Code.compiler_options(ignore_module_conflict: true)
Code.with_diagnostics(fn -> Code.compile_string(server) end)

groups = [
  {"コンパイルのエラー", compile, &Collect.diagnose/1},
  {"コンパイルの警告", warnings, &Collect.diagnose/1},
  {"実行時のエラー", runtime, &Collect.run/1},
  {"プロセスとOTPのエラー", process, &Collect.run/1}
]

total =
  groups |> Enum.map(fn {_, list, _} -> length(list) end) |> Enum.sum()

body =
  Enum.map_join(groups, "\n", fn {title, items, collect} ->
    sections = Enum.map_join(items, "\n", &Collect.section(&1, collect))

    note =
      if title =~ "プロセス",
        do: "\n使うGenServer\n\n```elixir\n#{server}```\n"

    "## #{title}\n#{note}\n#{sections}"
  end)

page = """
# エラー図鑑

学び始めに出会いやすいエラーと警告を、実際に起こして集めました。全部で#{total}件です。表示はElixir #{System.version()}のものです。

このファイルは`collect.exs`から作っています。直すときは`collect.exs`を編集し、`elixir collect.exs --write`を実行します。

## 読む順番

1. **丸かっこの中の名前**で種類を知る（`MatchError`、`KeyError`など）
2. **続く説明**で、実際の値を見る。多くの場合、合わなかった値がそのまま表示される
3. **自分のファイル名と行番号**がある最初の行を探す。ライブラリの中の行から読み始めない
4. 警告も読む。Elixir 1.20では、実行すると必ず失敗する箇所を警告で知らせることがある

#{body}
"""

if "--write" in System.argv() do
  File.write!(Path.join(__DIR__, "README.md"), String.trim(page) <> "\n")
end

IO.puts("エラー図鑑: #{total}件を集めた")
