# <b>22章</b> <span>Erlang/OTPを読み解く</span><small>Elixirの土台へ降りていく</small>

## 本章の学習目標

- 短いErlangのコードを、Elixirに読み替えられる
- GenServerやSupervisorの土台が、OTPのどの部品なのかを説明できる
- Erlangの公式文書とエラーの表示から、必要な情報を見つけられる

## Elixirのコードの下では、何が動いているのか

ここまで、Elixirのコードを書いてきました。
ところが、エラーの表示には`gen_server.erl`というファイル名が現れ、調べものをすると、小文字と大文字が見慣れない並び方をしたコードに行き当たります。

それは、Elixirの土台であるErlangのコードです。
第1章で見たとおり、Erlang VMも、監視ツリーの考え方も、Elixirが生まれるずっと前から、Erlangの世界で育てられてきました。

建物にたとえると、Elixirは上の階の部屋です。普段の暮らしは、部屋のなかだけで足ります。
しかし、水が出なくなったときは、床下の配管がどうつながっているかを知っている人のほうが、早く直せます。

本章では、その床下に降ります。目標は、Erlangで開発できるようになることではなく、**読めるようになること**です。
読めると、次の場面で困らなくなります。

- エラーの記録に、Erlangの書き方が混ざっている
- 使いたい機能の説明が、Erlangの公式文書にしかない
- Elixirに同じものがない、OTPの便利な部品を使いたい

急いで読む必要はありません。第10章と第11章の内容を思い出しながら、1つずつ見比べていきましょう。

## Erlangの文法を、Elixirと見比べる

第16章で、投票を数えるErlangのコードを少しだけ読みました。
今度は、もっと小さな関数で、記号の意味を1つずつ確かめます。

<span class="listing-number">**サンプルコード22-1**　label.erl</span>

```erlang
%% 選択肢の見せ方を決める
-module(label).
-export([show/1, total/1]).

show({Option, 0}) ->
    <<Option/binary, ": まだ票がありません"/utf8>>;
show({Option, Votes}) when Votes > 0 ->
    Count = integer_to_binary(Votes),
    <<Option/binary, ": ", Count/binary, "票"/utf8>>.

%% 得票数を合計する
total([]) ->
    0;
total([{_Option, Votes} | Rest]) ->
    Votes + total(Rest).
```

はじめて見ると、記号の多さに驚くでしょう。
先に、同じ内容をElixirで書いたものを読んでください。ファイルの後半では、上のErlangのファイルを読み込み、両方の結果を比べています。

<span class="listing-number">**サンプルコード22-1**　label.exs</span>

```elixir
defmodule Label do
  def show({option, 0}), do: "#{option}: まだ票がありません"

  def show({option, votes}) when votes > 0 do
    count = Integer.to_string(votes)
    "#{option}: #{count}票"
  end

  def total([]), do: 0
  def total([{_option, votes} | rest]), do: votes + total(rest)
end

# Erlangのファイルをコンパイルして、読み込む
{:ok, :label, code} = :compile.file(~c"label.erl", [:binary])
{:module, :label} = :code.load_binary(:label, ~c"label.erl", code)

results = [{"寿司", 3}, {"そば", 0}]
for result <- results, do: IO.puts(:label.show(result))
IO.puts("合計: #{:label.total(results)}")

same? =
  Enum.map(results, &Label.show/1) == Enum.map(results, &:label.show/1)

IO.inspect(same?, label: "Elixirで書いたものと同じ結果")
```

実行結果：

```
寿司: 3票
そば: まだ票がありません
合計: 3
Elixirで書いたものと同じ結果: true
```

結果は同じでした。書き方は違っても、していることは同じです。
では、Erlangのほうを、上から順に読んでいきます。

### 大文字は変数、小文字はアトム

いちばん混乱しやすいのが、ここです。Elixirの感覚とは、反対になります。

| 書き方 | Erlangでの意味 | Elixirで書くと |
|---|---|---|
| `Votes` | 変数 | `votes` |
| `votes` | アトム | `:votes` |
| `label` | アトム（モジュールの名前） | `:label` |
| `_Option` | 使わない変数 | `_option` |

Erlangでは、小文字で始まる名前は、それだけでアトムです。印を付ける必要がないので、`:`がありません。
代わりに、変数のほうを大文字で始めて区別します。

読むときは、「大文字を見たら変数」とだけ覚えてください。残りはアトムか、関数の名前です。

### 文の終わりは、3種類ある

Elixirでは、改行と`end`で区切ります。Erlangでは、記号で区切ります。

| 記号 | 意味 | 日本語の文章なら |
|---|---|---|
| `,` | 同じ節のなかで、次の式へ続く | 読点 |
| `;` | 次の節へ続く | 「または」 |
| `.` | 関数がすべて終わる | 句点 |

`show`の1つ目の節の終わりは`;`、2つ目の節の終わりは`.`です。
「票が0の場合はこう。または、0より大きい場合はこう。」と読めば、記号の役割がそのまま伝わります。

`->`は、Elixirの`do`にあたります。`when`は、同じ意味のガードです。

### 二重引用符は、文字列ではない

`<<Option/binary, ": ", Count/binary, "票"/utf8>>`は、Elixirの`"#{option}: #{count}票"`にあたります。
かなり違って見えるのは、Erlangの`"..."`が、Elixirの文字列ではなく、文字リストだからです。

Elixirの文字列の正体は、第3章で触れたとおり、UTF-8のバイト列（バイナリ）です。
Erlangでバイナリを作るには、`<<`と`>>`で囲みます。

- `Option/binary`: 変数の中身を、バイナリとしてつなげる
- `"票"/utf8`: 英数字以外の文字を、UTF-8のバイト列にする

`/utf8`を付け忘れると、日本語は正しい文字になりません。
Erlangのファイルに日本語の文字列を書く機会は少ないので、「`<<...>>`があれば、文字列かデータのかたまり」とわかれば十分です。

### 公開する関数は、最初に並べる

`-`で始まる行は、モジュールへの指定です。

| Erlang | Elixir |
|---|---|
| `-module(label).` | `defmodule`で名前を付ける |
| `-export([show/1, total/1]).` | `def`で定義する |
| 書かれていない関数 | `defp`で定義する |
| `%% 説明` | `# 説明` |

`show/1`の`/1`は、もうおなじみの、引数の数です。
この書き方が、Erlangから受け継いだものだとわかります。

### 関数を呼び出す

ほかのモジュールの関数は、`.`ではなく`:`で呼びます。

| Erlang | Elixir |
|---|---|
| `lists:reverse(List)` | `:lists.reverse(list)` |
| `fun(N) -> N + 1 end` | `fn n -> n + 1 end` |
| `Add(1)` | `add.(1)` |
| `fun lists:sum/1` | `&:lists.sum/1` |
| `Pid ! Message` | `send(pid, message)` |

Elixirで、Erlangのモジュールに`:`を付けて呼ぶ理由も、これで説明できます。
`:lists`は、`lists`という名前のアトムです。モジュールの名前はアトムなので、そのまま書いているだけです。
`String`のようなElixirのモジュール名も、正体は`:"Elixir.String"`というアトムです。

### Erlangの対話環境で試す

Erlangにも、IExにあたる対話環境があります。ターミナルで`erl`と入力すると起動します。

```
1> lists:reverse([1, 2, 3]).
[3,2,1]
2> X = 1.
1
3> X = 2.
** exception error: no match of right hand side value 2
4> q().
```

行の終わりには、必ず`.`を付けます。付け忘れると、続きを待ったまま、何も起こりません。
終わるときは、`q().`と入力します。

3行目に注目してください。Erlangの変数は、一度値が決まると、束縛し直せません。
`X = 2`は、「1と2は同じか」というパターンマッチになり、失敗しました。
Elixirなら、名前の指す先が変わるだけです。いまの値と比べたいときに`^`が必要なのは、再束縛を許したからでした。Erlangのコードに`^`が出てこないのも、このためです。

## GenServerを、gen_serverと見比べる

次は、第10章と第11章で作った、投票サーバーと監視役です。
長く見えますが、形はもう知っています。Elixirのどの部分にあたるかを、思い出しながら読んでください。

<span class="listing-number">**サンプルコード22-2**　poll_server.erl</span>

```erlang
%% 投票1件を受け持つプロセス
-module(poll_server).
-behaviour(gen_server).

-export([start_link/1, vote/2, votes/0]).
-export([init/1, handle_call/3, handle_cast/2]).

%% 使う側が呼ぶ関数
start_link(Options) ->
    gen_server:start_link({local, ?MODULE}, ?MODULE, Options, []).

vote(Voter, Option) ->
    gen_server:call(?MODULE, {vote, Voter, Option}).

votes() ->
    gen_server:call(?MODULE, votes).

%% コールバック
init(Options) ->
    {ok, #{options => Options, votes => #{}}}.

handle_call({vote, Voter, Option}, _From, State) ->
    #{options := Options, votes := Votes} = State,
    case lists:member(Option, Options) of
        true ->
            NewVotes = Votes#{Voter => Option},
            {reply, ok, State#{votes := NewVotes}};
        false ->
            {reply, {error, unknown_option}, State}
    end;
handle_call(votes, _From, State) ->
    {reply, maps:get(votes, State), State}.

handle_cast(_Request, State) ->
    {noreply, State}.
```

初めて見る書き方は、次の4つだけです。

- `?MODULE`は、このモジュールの名前に置き換わる。Elixirの`__MODULE__`にあたる
- `{local, ?MODULE}`は、プロセスに付ける名前の指定。Elixirの`name: __MODULE__`にあたる
- `#{votes => #{}}`は、マップを作る。Elixirの`%{votes: %{}}`にあたる
- `State#{votes := NewVotes}`は、マップの更新。Elixirの`%{state | votes: new_votes}`にあたり、キーがなければエラーになる

パターンマッチに使うときも、`#{options := Options}`のように`:=`を書きます。
`=>`は「作る、または足す」、`:=`は「すでにあるものを使う」と区別しています。

コールバックの名前も、引数の順番も、戻り値の形も、Elixirとまったく同じです。
Elixirが真似をしたのではありません。**同じ部品を使っている**からです。

監視役も見てみましょう。

<span class="listing-number">**サンプルコード22-2**　poll_sup.erl</span>

```erlang
%% poll_serverを見張る監視役
-module(poll_sup).
-behaviour(supervisor).
-export([start_link/1, init/1]).

start_link(Options) ->
    supervisor:start_link(?MODULE, Options).

init(Options) ->
    Flags = #{strategy => one_for_one, intensity => 3, period => 5},
    Child = #{id => poll_server,
              start => {poll_server, start_link, [Options]},
              restart => permanent},
    {ok, {Flags, [Child]}}.
```

`Flags`が再起動の方針、`Child`が子の起動のしかたです。
第11章では`use GenServer`が用意した`child_spec/1`に任せていた内容が、ここではすべて目に見えています。

| ここでの書き方 | 第11章での書き方 |
|---|---|
| `strategy => one_for_one` | `strategy: :one_for_one` |
| `intensity => 3` | `max_restarts: 3` |
| `period => 5` | `max_seconds: 5` |
| `start => {モジュール, 関数, 引数のリスト}` | `child_spec/1`のなかにある`start:` |

Erlangで書いた2つのファイルを、Elixirから使ってみます。

<span class="listing-number">**サンプルコード22-2**　run.exs</span>

```elixir
Logger.configure(level: :none)

for name <- [:poll_server, :poll_sup] do
  file = ~c"#{name}.erl"
  {:ok, ^name, code} = :compile.file(file, [:binary])
  {:module, ^name} = :code.load_binary(name, file, code)
end

{:ok, sup} = :poll_sup.start_link(["カレー", "寿司"])

IO.inspect(:poll_server.vote("花子", "寿司"), label: "花子")
IO.inspect(:poll_server.vote("太郎", "ピザ"), label: "太郎")
IO.inspect(:poll_server.votes(), label: "票")

# Elixirの道具が、Erlangのプロセスにもそのまま使える
[{id, pid, _type, _modules}] = Supervisor.which_children(sup)
Process.exit(pid, :kill)
Process.sleep(50)
IO.inspect(Process.whereis(id) != pid, label: "置き換わったか")
IO.inspect(GenServer.call(:poll_server, :votes), label: "再起動のあと")
```

実行結果：

```
花子: :ok
太郎: {:error, :unknown_option}
票: %{"花子" => "寿司"}
置き換わったか: true
再起動のあと: %{}
```

`Supervisor.which_children/1`も`GenServer.call/2`も、Erlangで書かれたプロセスに、そのまま使えました。
Elixirから見て、相手がどちらの言語で書かれているかは、関係がないのです。

Mixプロジェクトなら、`.erl`のファイルを`src/`に置くだけで済みます。例の前半で行ったコンパイルと読み込みは、Mixが受け持ちます。

## GenServer.callの下にあるもの

「同じ部品を使っている」ことを、もう一段降りて確かめます。
第9章では`send`と`receive`だけで、第10章ではGenServerで、状態を持つプロセスを作りました。その2つを、ここでつなぎます。

<span class="listing-number">**サンプルコード22-3**　raw_call.exs</span>

```elixir
defmodule Counter do
  use GenServer

  @impl true
  def init(count), do: {:ok, count}

  @impl true
  def handle_call({:add, n}, _from, count) do
    {:reply, count + n, count + n}
  end
end

# Elixirの窓口と、その下にあるErlangの窓口
{:ok, pid} = :gen_server.start_link(Counter, 0, [])
IO.inspect(GenServer.call(pid, {:add, 1}), label: "GenServer.call")
IO.inspect(:gen_server.call(pid, {:add, 1}), label: ":gen_server.call")

# さらにその下では、決まった形のメッセージが行き来している
ref = make_ref()
send(pid, {:"$gen_call", {self(), ref}, {:add, 1}})

receive do
  {^ref, reply} -> IO.inspect(reply, label: "sendとreceive")
end
```

実行結果：

```
GenServer.call: 1
:gen_server.call: 2
sendとreceive: 3
```

同じサーバーに、3通りの方法で頼みました。どれも、同じように1が足されています。

1つ目が、いつもの`GenServer.call/2`です。
2つ目では、Erlangの`:gen_server.call/2`を呼びました。サーバーのほうも、`:gen_server.start_link/3`で起動しています。どちらの言語の窓口を使っても、内側では同じ部品が働くので、自由に組み合わせられます。

3つ目では、GenServerの関数を使っていません。
`{:"$gen_call", {宛先, 目印}, 依頼}`という形のタプルを送り、`{目印, 返事}`という形のタプルを受け取りました。
第9章で書いた、`{self(), ref, request}`を送って`{^ref, reply}`を待つコードと、ほとんど同じです。

つまり、`GenServer.call/2`は、特別な通信のしくみではありません。
決まった形のメッセージを送り、返事を待っているだけです。
サーバーの側では、`gen_server`が`receive`で待っていて、届いたものを印で振り分けます。

- `"$gen_call"`が付いていれば、`handle_call/3`に渡す
- `"$gen_cast"`が付いていれば、`handle_cast/2`に渡す
- どちらでもなければ、`handle_info/2`に渡す

普通のメッセージが`handle_info/2`に届く理由も、これで説明が付きます。決まった印が付いていないからです。

なお、3つ目の書き方は、しくみを見るためのものです。
このメッセージの形は、OTPの内側の決まりなので、将来変わる可能性があります。時間切れや、相手が落ちたときの処理もありません。実際のコードでは、必ず`GenServer.call/2`を使ってください。

### 自作のサーバーに、足りなかったもの

第10章の`MiniServer`も、本物に近い働きをしました。では、本物は何を加えているのでしょうか。

<span class="listing-number">**サンプルコード22-4**　sys_messages.exs</span>

```elixir
defmodule Counter do
  use GenServer

  def add(pid, n), do: GenServer.call(pid, {:add, n})

  @impl true
  def init(count), do: {:ok, count}

  @impl true
  def handle_call({:add, n}, _from, count), do: {:reply, :ok, count + n}
end

{:ok, pid} = GenServer.start_link(Counter, 0)

# これから受け取る依頼を数えるように頼む
:ok = :sys.statistics(pid, true)
for n <- 1..3, do: Counter.add(pid, n)

{:ok, stats} = :sys.statistics(pid, :get)
IO.inspect(stats[:messages_in], label: "受け取った数")
IO.inspect(:sys.get_state(pid), label: "いまの状態")
IO.inspect(:proc_lib.initial_call(pid), label: "起動した関数")

# receiveだけで作ったプロセスは、共通の問い合わせに答えられない
handmade = spawn(fn -> receive(do: (:stop -> :ok)) end)

try do
  :sys.get_state(handmade, 100)
catch
  :exit, {:timeout, _} -> IO.puts("手作りのプロセス: 返事がない")
end
```

実行結果：

```
受け取った数: 3
いまの状態: 6
起動した関数: {Counter, :init, [:Argument__1]}
手作りのプロセス: 返事がない
```

`Counter`には、受け取った数を数えるコードも、状態を外に見せるコードも書いていません。
それでも、`:sys`モジュールの関数で頼むと、答えが返ってきました。

GenServerは、利用者の依頼のほかに、**システムメッセージ**と呼ばれる、共通の問い合わせにも答えるように作られています。
状態を見せる、一時停止する、受け取ったものを数える、といった問い合わせです。
OTPの作法に従うプロセスは、どれも同じ問い合わせに答えます。だから、第12章のObserverや、第21章の調査の道具は、中身を知らないプロセスでも調べられます。

`receive`だけで作ったプロセスは、この問い合わせを知りません。メールボックスに入れたまま、返事をしませんでした。

もう1つ、`:proc_lib`というモジュールが働いています。
`:proc_lib.initial_call/1`は、そのプロセスが、どの関数から始まったのかを答えます。`:proc_lib`は、起動したときに、この情報と、誰に起動されたかを記録しておきます。落ちたときの報告に、くわしい情報が載るのはこのためです。

長く動くプロセスを、`spawn/1`ではなくGenServerで作ることを勧めてきた理由が、ここにもあります。

| | `spawn`と`receive` | GenServer |
|---|---|---|
| 外から状態を調べる | 自分で作る | 共通の道具で調べられる |
| 落ちたときの記録 | 例外の内容だけ | 最後のメッセージと、そのときの状態も残る |
| 監視ツリーに入れる | 決まりを自分で守る | はじめから従っている |

## 段階のある処理を、gen_statemで書く

OTPには、GenServerとSupervisorのほかにも、出来合いの部品があります。
そのなかで、Elixirに専用の窓口がなく、Erlangのものを直接使うのが、**gen_statem**です。名前は、汎用の状態機械（generic state machine）を縮めたものです。

「状態機械」と聞くと難しそうですが、身近なものです。
投票には、準備中、受付中、締め切り後という段階があります。同じ「投票する」という依頼でも、どの段階にいるかで、答えが変わります。
このように、**いまの段階によって、同じ依頼への答え方が変わるもの**が、状態機械です。注文の処理、信号機、電話の通話など、あちこちにあります。

段階を変数に入れ、`switch`で分ける書き方と比べましょう。

※ここではJavaで表現しますが、段階を列挙型で表し、条件で分ける書き方は、どの言語でもよく使われます。

<span class="listing-number">**サンプルコード22-5**　PollFlow.java</span>

```java
enum State { DRAFT, OPEN, CLOSED }

class PollFlow {
    private State state = State.DRAFT;
    private final List<String> votes = new ArrayList<>();
    synchronized String publish() {
        if (state != State.DRAFT) return "公開済み";
        state = State.OPEN;
        return "公開した";
    }

    synchronized String vote(String option) {
        return switch (state) {
            case DRAFT -> "まだ始まっていない";
            case OPEN -> { votes.add(option); yield "受け付けた"; }
            case CLOSED -> "締め切った";
        };
    }

    // 時間がきたら、別のしくみから呼び出してもらう
    synchronized void close() { state = State.CLOSED; }
}

void main() {
    var poll = new PollFlow();
    IO.println(poll.vote("寿司"));
    IO.println(poll.publish() + "、" + poll.vote("寿司"));
    poll.close();
    IO.println(poll.vote("カレー"));
}
```

実行結果：

```
まだ始まっていない
公開した、受け付けた
締め切った
```

短いうちは、これで十分に読めます。
段階と依頼の種類が増えると、メソッドごとに`switch`が並び、「受付中には何ができるのか」を知るには、すべてのメソッドを見て回ることになります。
時間がきたら締め切る処理も、別に用意しなければなりません。

`gen_statem`では、段階のほうを中心にして書きます。

<span class="listing-number">**サンプルコード22-5**　poll_flow.exs</span>

```elixir
defmodule PollFlow do
  @behaviour :gen_statem

  def start_link(ms), do: :gen_statem.start_link(__MODULE__, ms, [])
  def publish(pid), do: :gen_statem.call(pid, :publish)
  def vote(pid, option), do: :gen_statem.call(pid, {:vote, option})

  # 状態の名前と同じ名前の関数を呼んでもらう
  @impl true
  def callback_mode, do: :state_functions

  # はじめの状態は :draft。データは、状態とは別に持つ
  @impl true
  def init(ms), do: {:ok, :draft, %{ms: ms, votes: []}}

  # 準備中
  def draft({:call, from}, :publish, data) do
    actions = [{:reply, from, :ok}, {:state_timeout, data.ms, :close}]
    {:next_state, :open, data, actions}
  end

  def draft({:call, from}, {:vote, _option}, _data) do
    {:keep_state_and_data, {:reply, from, {:error, :not_open}}}
  end

  # 受付中
  def open({:call, from}, {:vote, option}, data) do
    data = %{data | votes: [option | data.votes]}
    {:keep_state, data, {:reply, from, :ok}}
  end

  def open({:call, from}, :publish, _data) do
    {:keep_state_and_data, {:reply, from, {:error, :already_open}}}
  end

  def open(:state_timeout, :close, data),
    do: {:next_state, :closed, data}

  # 締め切り後は、何を頼まれても断る
  def closed({:call, from}, _request, _data) do
    {:keep_state_and_data, {:reply, from, {:error, :closed}}}
  end
end

{:ok, pid} = PollFlow.start_link(100)
IO.inspect(PollFlow.vote(pid, "寿司"), label: "準備中の投票")
IO.inspect(PollFlow.publish(pid), label: "公開")
IO.inspect(PollFlow.vote(pid, "寿司"), label: "受付中の投票")
Process.sleep(150)
IO.inspect(PollFlow.vote(pid, "カレー"), label: "締め切り後の投票")
IO.inspect(:sys.get_state(pid), label: "状態とデータ")
```

実行結果：

```
準備中の投票: {:error, :not_open}
公開: :ok
受付中の投票: :ok
締め切り後の投票: {:error, :closed}
状態とデータ: {:closed, %{ms: 100, votes: ["寿司"]}}
```

少し長いので、3つに分けて見ていきます。

### 段階の名前が、そのまま関数の名前になる

`callback_mode/0`で`:state_functions`を選ぶと、いまの段階と同じ名前の関数が呼ばれます。
準備中に届いた依頼は`draft/3`に、受付中に届いた依頼は`open/3`に渡ります。
「受付中には何ができるのか」は、`open`の節だけを読めばわかります。

引数は、どの段階でも同じ3つです。

1. どうやって届いたか。`{:call, from}`なら、返事を待っている依頼
2. 届いた内容
3. 持っているデータ

GenServerでは、投票の一覧も「締め切ったかどうか」も、1つの状態に入れていました。
`gen_statem`では、段階（`:draft`、`:open`、`:closed`）と、データ（票の一覧など）を分けて持ちます。

### 戻り値で、次の段階を伝える

戻り値は、やはり指示書です。読み方を並べておきます。

| 戻り値 | 意味 |
|---|---|
| `{:next_state, :open, data, actions}` | `:open`の段階に移る |
| `{:keep_state, data, actions}` | 段階はそのままで、データを更新する |
| `{:keep_state_and_data, actions}` | 何も変えない |

`actions`には、ついでに頼むことを書きます。`{:reply, from, :ok}`は、「この返事を送ってほしい」という依頼です。
GenServerの`{:reply, 返事, 状態}`では1つにまとまっていたものが、分かれただけです。

### 段階が変われば、予約も消える

`{:state_timeout, data.ms, :close}`は、「この段階のまま、決めた時間がたったら知らせてほしい」という予約です。
時間がくると、`open(:state_timeout, :close, data)`が呼ばれます。

第10章の`Process.send_after/3`でも、同じことができました。違いは、段階が変わったときに現れます。
手動で早めに締め切ったとします。`send_after`の予約は残っているので、あとから届いた知らせを、「もう締め切ったから無視する」と判断するコードが要ります。
`state_timeout`は、段階が変わると、自動で取り消されます。「古い予約が、忘れたころに届く」という不具合が、はじめから起こりません。

### どちらを選ぶのか

何でも`gen_statem`にする必要はありません。Erlangの公式文書も、単純なものは`gen_server`で足りると説明しています。

- 段階が2つか3つで、違いが少ない: GenServerを使い、第7章の`Poll.vote/3`のように、関数の節で分ける
- 段階ごとに、できることや待ち時間が大きく違う: `gen_statem`を使う

迷ったら、GenServerから始めてください。
`case state.status do`のような分岐が、あちこちのコールバックに現れたら、`gen_statem`を考える合図です。

## 落ちたときの記録を読む

本番でいちばん役に立つのは、落ちたときの記録を読む力です。
10個のものを0人で分けようとして落ちたGenServerの記録を、2つの言語で見比べます。どちらも、はじめの部分だけを載せます。まず、Elixirで書いたものです。

```
[error] GenServer #PID<0.108.0> terminating
** (ArithmeticError) bad argument in arithmetic expression
    :erlang.div(10, 0)
    crash.exs:5: Desk.handle_call/3
    (stdlib 8.1.3) gen_server.erl:2470: :gen_server.try_handle_call/4
    (stdlib 8.1.3) gen_server.erl:2499: :gen_server.handle_msg/3
    (stdlib 8.1.3) proc_lib.erl:333: :proc_lib.init_p_do_apply/3
Last message (from #PID<0.101.0>): {:share, 0}
State: 10
```

次は、同じ処理をErlangで書き、Erlangだけで動かしたときの記録です。

```
=ERROR REPORT==== 27-Dec-2026::01:29:01.799855 ===
** Generic server <0.89.0> terminating 
** Last message in was {share,0}
** When Server state == 10
** Reason for termination ==
** {badarith,[{erlang,'div',
                      [10,0],
                      [{error_info,#{module => erl_erts_errors}}]},
              {d,handle_call,3,[{file,"d.erl"},{line,3}]},
```

書かれていることは、同じです。知りたいことがどこにあるかを、対応させてみます。

| 知りたいこと | Elixirの記録 | Erlangの記録 |
|---|---|---|
| なぜ落ちたか | `(ArithmeticError)`の行 | `badarith` |
| どこで落ちたか | `crash.exs:5` | `{file,"d.erl"},{line,3}` |
| 何を受け取って落ちたか | `Last message` | `Last message in was` |
| そのときの状態 | `State` | `When Server state` |

第2章で、「かっこのなかに`stdlib`とある行は、読み飛ばしてよい」と説明しました。
いまなら、その行に何が書かれているかも読めます。`:proc_lib`がプロセスを起動し、`:gen_server`がメッセージを受け取り、自分の書いた`handle_call/3`を呼び出した、という道のりです。

最後のメッセージと状態がそろっていれば、IExで`Desk.handle_call({:share, 0}, nil, 10)`と呼び出すだけで、同じ失敗を再現できます。
計算を純粋な関数に分けておくことの利点が、ここでも効いてきます。

### 理由に使われる、Erlangの名前

落ちた理由には、Erlangの短い名前がよく現れます。
Elixirは、自分の例外の名前に置き換えて表示しますが、`{:EXIT, ...}`や`{:DOWN, ...}`のメッセージのなかでは、元の名前のまま届きます。

| Erlangの名前 | Elixirの例外 | 意味 |
|---|---|---|
| `badarg` | `ArgumentError` | 引数が正しくない |
| `badarith` | `ArithmeticError` | 計算できない値だった |
| `{badmatch, 値}` | `MatchError` | `=`の左右が合わない |
| `function_clause` | `FunctionClauseError` | どの節にも合わない |
| `{case_clause, 値}` | `CaseClauseError` | `case`のどこにも合わない |
| `undef` | `UndefinedFunctionError` | 関数がない |

例外ではなく、プロセスの終わり方を表す名前もあります。

| 名前 | 意味 | 異常か |
|---|---|---|
| `normal` | 仕事を終えて終わった | いいえ |
| `shutdown` | 監視役に頼まれて終わった | いいえ |
| `killed` | 強制終了された | はい |
| `noproc` | 呼び出した相手が、いなかった | はい |

## Erlangの公式文書を歩く

Elixirの文書に載っていないことを調べるときは、Erlangの公式文書（`https://www.erlang.org/doc/`）を開きます。
量が多いので、目的ごとに入り口を覚えておくと迷いません。

| 知りたいこと | 開く場所 |
|---|---|
| 関数の使い方 | `stdlib`か`kernel`の、モジュールの一覧 |
| GenServerや監視ツリーの考え方 | OTP Design Principles |
| 速さやメモリの注意点 | Efficiency Guide |
| プロセスやアトムの数の上限 | System Limits |

関数の使い方なら、IExからも調べられます。

```
iex> h :lists.reverse/1

  @spec reverse(list1) :: list2 when list1: [t], list2: [t], t: term()

Returns a list containing the elements in `List1` in reverse order.
```

型の部分は、第15章の`@spec`と同じように読めます。
ここでは、「`t`という型の要素を持つリストを受け取り、同じ型の要素を持つリストを返す」という意味です。

例として載っているコードは、Erlangの書き方です。本章の表を使い、次の順に読み替えてください。

1. 大文字で始まる変数を、小文字にする
2. 小文字だけの名前に、`:`を付ける
3. `モジュール:関数`を、`:モジュール.関数`にする
4. `"..."`を、`~c"..."`にする

4つ目は、第16章で説明した文字リストです。忘れると`badarg`になることが多いので、うまく動かないときは、まずここを疑います。

## OTPの地図

**OTP**は、Open Telecom Platform（電気通信のための基盤）の頭文字です。電話の交換機を作るために生まれた名前ですが、いまは、用途を問わず使われています。
名前を聞いただけでは、何を指すのかがわかりにくいので、本書で触れたものを並べておきます。

| OTPの部品 | 役割 | Elixirで使うとき | 本書 |
|---|---|---|---|
| `gen_server` | 状態を持つサーバー | `GenServer` | 10章 |
| `supervisor` | 見張りと再起動 | `Supervisor` | 11章 |
| `application` | 起動と停止の単位 | `Application` | 12章 |
| `ets` | メモリに置く表 | `:ets` | 13章 |
| `gen_statem` | 段階のある処理 | `:gen_statem` | 22章 |
| `sys`、`proc_lib` | 共通の問い合わせと起動 | `:sys`、`:proc_lib` | 22章 |
| `global`、`erpc` | ノードをまたぐ名前と呼び出し | `:global`、`:erpc` | 20章 |
| `logger` | ログの記録 | `Logger` | 21章 |
| リリース | 配布できる形にまとめる | `mix release` | 21章 |

右から2列目を見ると、Elixirが包み直したものと、そのまま使うものがあるとわかります。
包み直すほどでもないものは、わざわざ包まない、というのがElixirの方針です。`:`で始まるモジュールを使うのは、裏技ではなく、普通の書き方です。

反対に、`Registry`、`DynamicSupervisor`、`Task`、`Agent`は、OTPの部品を組み合わせて、Elixirの側で作られたものです。
Erlangのプロジェクトを読むときに、同じ名前のものは出てきません。

OTPには、動いているシステムを止めずに、コードを新しい版に入れ替えるしくみもあります。
電話の交換機では欠かせない機能でした。ただし、動いている状態を、新しい版の形に直す手順まで用意しなければならず、手間がかかります。
Webアプリでは、第21章のように、新しい版を起動して順に切り替える方法が、ほとんどの場合に適しています。

## QuickPollを育てる

`gen_statem`を学んだので、QuickPollの投票サーバーも、書き換えたほうがよいのでしょうか。
第10章の「GenServerにする前に」と同じように、必要かどうかから考えます。

| 確かめること | いまのQuickPoll |
|---|---|
| 段階はいくつあるか | 受付中と締め切り後の2つ |
| 段階によって違うのは何か | 投票を受けるか、断るか |
| 時間で変わることはあるか | 使われないときに終わるだけ |

違いは`Poll.vote/3`の1つの節に収まっているので、書き換えません。
いまの形なら、プロセスを起動しなくても、締め切り後に投票できないことをテストできます。

次のような機能を加えるときには、見直す価値があります。

- 公開する前に、内容を直せる準備中の段階を設ける
- 締め切りの5分前に、画面に知らせる
- 締め切ったあと、10分間だけ、作った人が取り消せる

段階が増え、それぞれに待ち時間と、できることの違いが生まれるからです。
新しい部品を知ったときに、すぐ使うのではなく、「いまの形で困っていることは何か」を先に考える。これも、本書で繰り返してきた進め方です。

## この先の学び方

Elixirの世界は、Webのほかにも広がっています。

| 分野 | 名前 | できること |
|---|---|---|
| 組み込み機器 | Nerves | 小さな機械に、監視ツリーごと載せる |
| 数値計算、機械学習 | Nx、Bumblebee | 行列の計算と、学習済みのモデルの利用 |
| 対話できるノート | Livebook | 文章、コード、グラフを1つの画面で扱う |
| データの取り込み | Broadway | 大量のメッセージを、流量を調整しながら処理する |
| 後回しの仕事 | Oban | 失われては困る仕事を、データベースに記録して実行する |
| 静的な型 | Gleam | 同じErlang VMで動く、型付きの言語 |

次に読むものとしては、公式の入門（`https://hexdocs.pm/elixir/introduction.html`）を、はじめから通して読むことをすすめます。知っていることが増えたいま読むと、はじめは気付かなかった説明が目に留まるはずです。
Erlang VMの考え方を深めたいときは、Erlangの公式文書にある「OTP Design Principles」が、もっとも確かな資料です。本章の内容がわかれば、例のコードも読み進められます。
Erlangそのものを学びたくなったら、無料で読める「Learn You Some Erlang for Great Good!」（`https://learnyousomeerlang.com`）が、プロセスと監視ツリーを丁寧に説明しています。書かれた時期が古いので、細かい書き方は公式文書で確かめてください。

わからないことがあれば、Elixir Forum（`https://elixirforum.com`）で、過去の質問を探せます。日本語でも、勉強会やコミュニティが活動しています。

最後に、本書の最初の問いに戻りましょう。
関数型言語や、Erlang VMを学ぶ意味は、何だったのでしょうか。

落ちないように備えるのではなく、落ちても困らないように分ける。
変わる値を守るのではなく、変わらない値を渡し合う。
この2つの考え方は、ほかの言語で書くときにも、そのまま持っていけます。次に共有の変数にロックを付けようとしたとき、または、大きな`try`で全体を囲もうとしたとき、別の分け方がないかを思い出してみてください。

## 本章のまとめ

本章では、Elixirの土台であるErlang/OTPを、Elixirと見比べながら読みました。

- Erlangでは、大文字で始まるのが変数、小文字で始まるのがアトムである
- ElixirのGenServerとSupervisorは、Erlangの`gen_server`と`supervisor`を土台にしている
- `GenServer.call/2`は、決まった形のメッセージを送り、返事を待っている
- 段階によって答え方が大きく変わる処理には、`gen_statem`が向いている
- 落ちたときの記録は、理由、場所、最後のメッセージ、状態の4つを探して読む

## 章末演習

本章の演習課題は、GitHubリポジトリに用意しています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/exercises/chapter22/`</span>。
実際に手を動かしてコードを確認しながら理解を深めてください。
