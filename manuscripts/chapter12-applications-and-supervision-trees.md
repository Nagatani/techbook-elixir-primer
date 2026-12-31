# <b>12章</b> <span>アプリケーションと監視ツリー</span><small>動的なプロセスを組み立てる</small>

## 本章の学習目標

- アプリケーションの起動と監視ツリーの関係を説明できる
- `Registry`でプロセスに名前を付けられる
- `DynamicSupervisor`でプロセスを動的に増減できる
- 失敗が及ぶ範囲を考えて、監視ツリーを設計できる

## 増え続けるプロセスを、どう管理するのか

第11章のQuickPollは、`PollServer`という名前のプロセスが1つだけでした。
実際の投票アプリでは、利用者が投票を作るたびに、プロセスが1つずつ増えていきます。数も名前も、プログラムを書く時点ではわかりません。

解決したいことは、3つあります。

- 「昼食の投票」のように、あとから決まる名前で、プロセスを探したい
- 動いている間に、プロセスを増やしたり減らしたりしたい
- 1つの投票の失敗を、ほかの投票に広げたくない

順に道具を見てから、最後に、第2章で作ったMixプロジェクトへ組み込みます。

## Registryで名前を付ける

第11章では、`name: __MODULE__`のように、アトムを名前にしました。
投票ごとの名前も、`String.to_atom("昼食")`でアトムにすれば付けられそうに見えます。これは、してはいけません。

第3章で説明したとおり、一度作られたアトムは回収されず、数に上限があります。
利用者が投票を作るたびにアトムが増えると、いつか上限に達し、Erlang VM全体が止まります。
悪意のある人なら、でたらめな名前を送り続けるだけで、サーバーを止められます。

**Registry**は、名前とプロセスの対応を記録する台帳です。名前には、文字列でもタプルでも、好きな値を使えます。

<span class="listing-number">**サンプルコード12-1**　names.exs</span>

```elixir
defmodule Room do
  use Agent

  def start_link(id) do
    Agent.start_link(fn -> [] end, name: name(id))
  end

  def say(id, text), do: Agent.update(name(id), &[text | &1])
  def history(id), do: Agent.get(name(id), &Enum.reverse/1)

  # idは文字列のまま使う。アトムは増えない
  defp name(id), do: {:via, Registry, {Rooms, id}}
end

{:ok, _} = Registry.start_link(keys: :unique, name: Rooms)
{:ok, _} = Room.start_link("雑談")
{:ok, pid} = Room.start_link("質問")

Room.say("質問", "RegistryとGenServerの関係は？")
Room.say("質問", "名前からプロセスを探す台帳です")
IO.inspect(Room.history("質問"))

# 同じ名前では、2つ起動できない
{:error, {:already_started, ^pid}} = Room.start_link("質問")

# プロセスが終わると、名前も消える
IO.inspect(Registry.count(Rooms), label: "登録の数")
Agent.stop(pid)
Process.sleep(20)
IO.inspect(Registry.count(Rooms), label: "終わったあと")
```

実行結果：

```
["RegistryとGenServerの関係は？",
 "名前からプロセスを探す台帳です"]
登録の数: 2
終わったあと: 1
```

`{:via, Registry, {Rooms, id}}`は、「`Rooms`という台帳で、`id`に登録されたプロセス」という意味です。
この形の値は、`GenServer`や`Agent`の関数で、PIDの代わりにどこでも使えます。起動するときの`name:`に渡せば登録され、呼び出すときに渡せば検索されます。
書き方が少し長いので、`name/1`のような非公開の関数に閉じ込めておくのが定番です。

`keys: :unique`の台帳では、1つの名前に1つのプロセスしか登録できません。
同じ名前で2つ目を起動しようとすると、`{:already_started, pid}`という理由で断られます。
「なければ作る」という処理を2人が同時に行っても、片方だけが成功し、もう片方は、すでにいる相手のPIDを受け取れます。

プロセスが終わると、名前は自動で台帳から消えました。Registryは、登録したプロセスとリンクでつながっているからです。
終わった瞬間に消えるわけではなく、わずかな時間差があります。例のなかで少し待っているのは、そのためです。

### 台帳を、マップで作る場合

ほかの言語なら、名前とオブジェクトの対応をマップに入れるところです。

※ここではJavaで表現しますが、共有のマップに部屋を登録する作りは、多くの言語のWebアプリで見かけます。

<span class="listing-number">**サンプルコード12-1**　Rooms.java</span>

```java
class Room {
    private final List<String> history = new ArrayList<>();

    synchronized void say(String text) { history.add(text); }

    synchronized int size() { return history.size(); }
}

class Rooms {
    private final Map<String, Room> rooms = new ConcurrentHashMap<>();

    // なければ作り、あれば同じものを返す
    Room find(String id) {
        return rooms.computeIfAbsent(id, key -> new Room());
    }

    void remove(String id) { rooms.remove(id); }

    int count() { return rooms.size(); }
}

void main() {
    var rooms = new Rooms();
    rooms.find("質問").say("こんにちは");
    rooms.find("質問").say("質問があります");
    IO.println("質問の発言: " + rooms.find("質問").size());
    IO.println("部屋の数: " + rooms.count());
}
```

実行結果：

```
質問の発言: 2
部屋の数: 1
```

`ConcurrentHashMap`は、複数のスレッドから安全に使えるマップです。
`computeIfAbsent`のおかげで、2人が同時に`find`を呼んでも、同じ部屋が1つだけ作られます。

違いは、片付けにあります。
Javaでは、使い終わった部屋を`remove`で消すのは、書く人の仕事です。消し忘れると、部屋はメモリに残り続けます。
部屋の状態が壊れても、マップからは消えないので、次の人も同じ壊れた部屋を受け取ります。
Registryでは、プロセスの終わりが、そのまま登録の終わりです。どんな理由で終わっても、台帳に古いものは残りません。

## DynamicSupervisorで増やす

第11章のスーパーバイザーには、起動するときに子の一覧を渡しました。
**DynamicSupervisor**は、子がいない状態で始まり、動いている間に1つずつ増やせるスーパーバイザーです。

<span class="listing-number">**サンプルコード12-2**　dynamic.exs</span>

```elixir
defmodule Room do
  use Agent, restart: :transient

  def start_link(name), do: Agent.start_link(fn -> name end)
end

{:ok, sup} = DynamicSupervisor.start_link(name: RoomSupervisor)
count = fn -> DynamicSupervisor.count_children(sup).active end

pids =
  for name <- ["雑談", "質問", "連絡"] do
    {:ok, pid} = DynamicSupervisor.start_child(sup, {Room, name})
    pid
  end

IO.puts("増やしたあと: #{count.()}")

[first, second, _] = pids

# 正常に終わった子は、起動し直されない
Agent.stop(first)
IO.puts("1つ終えたあと: #{count.()}")

# 異常終了した子は、起動し直される
Process.exit(second, :kill)
Process.sleep(50)
IO.puts("1つ落ちたあと: #{count.()}")
```

実行結果：

```
増やしたあと: 3
1つ終えたあと: 2
1つ落ちたあと: 2
```

`DynamicSupervisor.start_child/2`に渡すのは、第11章と同じ、子の起動のしかたです。
起動した子は、その場で見張られます。

`restart: :transient`にしたので、自分から正常に終わった「雑談」は、起動し直されませんでした。
強制終了された「質問」は起動し直され、数は減っていません。
投票のように、いつか役目を終えるプロセスには、`:transient`が合います。既定の`:permanent`のままだと、終わらせるたびに起動し直されてしまいます。

### 再起動の上限を、全員で共有してしまう

このまま投票の数だけ子を増やせば、完成に見えます。
ところが、第11章で説明した再起動の上限は、1つのスーパーバイザーの下にいる子の、合計の回数でした。

10個の部屋のうち、部屋1だけを4回続けて落とします。残りの9部屋は、どうなるでしょうか。

<span class="listing-number">**サンプルコード12-3**　restart_limit.exs</span>

```elixir
Logger.configure(level: :none)

defmodule Room do
  use Agent

  def start_link(id), do: Agent.start_link(fn -> 0 end, name: name(id))
  def alive?(id), do: GenServer.whereis(name(id)) != nil

  # 部屋を落とし、立て直されるのを待つ
  def crash(id) do
    if pid = GenServer.whereis(name(id)), do: Process.exit(pid, :kill)
    Process.sleep(20)
  end

  defp name(id), do: {:via, Registry, {Rooms, id}}
end

run = fn label, child_spec ->
  {:ok, sup} = DynamicSupervisor.start_link(max_restarts: 3)
  Process.unlink(sup)

  for id <- 1..10 do
    {:ok, _} = DynamicSupervisor.start_child(sup, child_spec.(id))
  end

  # 部屋1だけを4回落とし、ほかの9部屋が無事かを数える
  for _ <- 1..4, do: Room.crash(1)
  IO.puts("#{label}: 無事な部屋 #{Enum.count(2..10, &Room.alive?/1)}")
  if Process.alive?(sup), do: DynamicSupervisor.stop(sup)
end

{:ok, _} = Registry.start_link(keys: :unique, name: Rooms)

run.("直接の子にする", fn id -> {Room, id} end)

run.("専用の監視役を挟む", fn id ->
  start =
    {Supervisor, :start_link, [[{Room, id}], [strategy: :one_for_one]]}

  %{id: id, type: :supervisor, restart: :temporary, start: start}
end)
```

実行結果：

```
直接の子にする: 無事な部屋 0
専用の監視役を挟む: 無事な部屋 9
```

直接の子にした場合、何も問題のない9部屋まで、すべて消えました。
部屋1の4回目の失敗で上限を超え、スーパーバイザーが、ほかの子を道連れにして終わったからです。

2つ目の方法では、部屋ごとに専用のスーパーバイザーを挟みました。
上限を超えて終わるのは、部屋1の監視役だけです。`restart: :temporary`なので、`DynamicSupervisor`は起動し直さず、回数にも数えません。ほかの部屋には何も起こりません。

`max_restarts:`を大きくするだけでは、解決になりません。問題を起こす部屋が増えれば、また同じことが起こります。
失敗の影響を分けたいなら、監視役を分ける。これが、監視ツリーの基本の考え方です。

## 監視ツリーを設計する

監視ツリーを設計するとは、「何が壊れたら、何を一緒に作り直すか」を決めることです。
次の順番で考えると、組み立てやすくなります。

1. 一緒に作り直すべきものを、1つのスーパーバイザーの下にまとめる
2. 互いに関係のないものを、別のスーパーバイザーに分ける
3. 頼られるものを、先に並べる

QuickPollに当てはめると、次の形になります。

<figure>
<img src="images/diagrams/chapter12-tree.svg" alt="最上位の監視役の下に、名前の台帳であるRegistryと、投票を増やすPollSupervisorが並ぶ。PollSupervisorの下には、投票ごとの監視役があり、それぞれが1つのサーバーを見張る">
<figcaption>QuickPollの監視ツリー</figcaption>
</figure>

`Registry`が落ちると、台帳は空になります。
動いている投票が台帳から外れたままだと、誰にも見つけてもらえません。そこで最上位を`:rest_for_one`にして、`Registry`が落ちたら、投票もすべて作り直すことにしました。
反対に、投票の側で何が起きても、`Registry`は影響を受けません。

### 起動と終了の順番

子は、書いた順に起動します。終わるときは、その逆です。確かめてみましょう。

<span class="listing-number">**サンプルコード12-4**　shutdown.exs</span>

```elixir
defmodule Part do
  use GenServer

  def start_link(name), do: GenServer.start_link(__MODULE__, name)

  def child_spec(name) do
    %{id: name, start: {__MODULE__, :start_link, [name]}}
  end

  @impl true
  def init(name) do
    # 終了の合図を受け取り、terminate/2 で片付ける
    Process.flag(:trap_exit, true)
    IO.puts("起動: #{name}")
    {:ok, name}
  end

  @impl true
  def terminate(reason, name) do
    IO.puts("終了: #{name}（#{inspect(reason)}）")
  end
end

children = [{Part, "データベース"}, {Part, "投票"}, {Part, "Webの入り口"}]
{:ok, sup} = Supervisor.start_link(children, strategy: :one_for_one)
Supervisor.stop(sup)
```

実行結果：

```
起動: データベース
起動: 投票
起動: Webの入り口
終了: Webの入り口（:shutdown）
終了: 投票（:shutdown）
終了: データベース（:shutdown）
```

最後に起動した「Webの入り口」が、最初に止まりました。
新しい依頼の受け付けを止めてから、投票を終え、最後にデータベースの接続を閉じます。仕事の途中で、頼っている相手が先にいなくなることはありません。

スーパーバイザーは、子に終了の合図を送り、終わるまで5秒待ちます。それでも終わらなければ、強制終了させます。
`terminate/2`で片付けをしたいときは、例のように`trap_exit`を設定しておきます。設定しなければ、合図を受け取った時点で終わります。

ただし、`terminate/2`は必ず呼ばれるものではありません。強制終了や停電では、動く機会がないからです。
大事なデータの保存を`terminate/2`に任せず、変わったときに保存しておきます。

### 起動の途中で、時間のかかることをしない

子は1つずつ順番に起動するので、`init/1`が終わるまで、次の子は起動できません。
外部のサービスへの接続を`init/1`で待つと、相手が止まっているだけで、アプリケーション全体が起動しなくなります。

時間のかかる準備は、第11章で見た`handle_continue/2`に回します。
つながらなければ落ちるのではなく、`Process.send_after/3`でしばらくあとにやり直す作りにしておくと、相手が戻ったときに、自然に復旧します。

## アプリケーションの起動

ここまでの部品を、Mixプロジェクトに組み立てます。
プロジェクトを新しく作るときは、`--sup`を付けると、監視ツリーのひな形が入ります。

```bash
mix new quick_poll --sup
```

違いは、`mix.exs`の1行と、`application.ex`というファイルです。

<span class="listing-number">**サンプルコード12-5**　quick_poll/mix.exs（抜粋）</span>

```elixir
  def application do
    [
      extra_applications: [:logger],
      mod: {QuickPoll.Application, []}
    ]
  end
```

`mod:`は、「このアプリケーションが起動したら、`QuickPoll.Application`の`start/2`を呼ぶ」という指定です。

<span class="listing-number">**サンプルコード12-5**　quick_poll/lib/quick_poll/application.ex</span>

```elixir
defmodule QuickPoll.Application do
  @moduledoc false
  use Application

  @impl true
  def start(_type, _args) do
    # Registryを先に起動する。落ちたら、投票も作り直す
    children = [
      {Registry, keys: :unique, name: QuickPoll.Registry},
      QuickPoll.PollSupervisor
    ]

    opts = [strategy: :rest_for_one, name: QuickPoll.Supervisor]
    Supervisor.start_link(children, opts)
  end
end
```

`start/2`がするのは、最上位のスーパーバイザーを起動して返すことだけです。
`main`関数のように、ここに処理の流れを書くわけではありません。何を動かし続けるかを、一覧で示します。

ここでの**アプリケーション**は、Erlangの用語です。画面のある製品という意味ではなく、起動と停止ができる部品の単位を指します。
`mix.exs`の`deps`に書いたライブラリも、多くは自分の監視ツリーを持つアプリケーションです。
`iex -S mix`や`mix run`で起動すると、Mixが依存関係の順にすべてを起動し、最後に自分のアプリケーションを起動します。
1つのErlang VMのなかで、いくつものアプリケーションが並んで動いているわけです。
標準ライブラリも例外ではありません。エラーの表示に`(stdlib 8.1.3)`や`(elixir 1.20.5)`と出るのは、その行のコードが、どのアプリケーションのものかを示しています。

ライブラリを追加しただけで、裏側でプロセスが動き始めることがあるのは、このためです。

## QuickPollを育てる

残りのファイルを見ていきます。
`lib/quick_poll/poll.ex`は、第7章の`Poll`に説明を加え、名前を`QuickPoll.Poll`に変えたものです。関数の中身は、変わっていません。

### 投票のサーバーと、その監視役

`PollServer`からは、名前の決め方を追い出しました。名前は、起動する側から受け取ります。

<span class="listing-number">**サンプルコード12-5**　quick_poll/lib/quick_poll/poll_server.ex</span>

```elixir
defmodule QuickPoll.PollServer do
  @moduledoc "投票1件を受け持つプロセス。決まりは QuickPoll.Poll に任せる。"
  use GenServer, restart: :transient

  alias QuickPoll.Poll

  def start_link({name, poll}) do
    GenServer.start_link(__MODULE__, poll, name: name)
  end

  def vote(server, voter, option) do
    GenServer.call(server, {:vote, voter, option})
  end

  def results(server), do: GenServer.call(server, :results)

  @impl true
  def init(poll), do: {:ok, poll}

  @impl true
  def handle_call({:vote, voter, option}, _from, poll) do
    case Poll.vote(poll, voter, option) do
      {:ok, new_poll} -> {:reply, :ok, new_poll}
      {:error, reason} -> {:reply, {:error, reason}, poll}
    end
  end

  def handle_call(:results, _from, poll) do
    {:reply, Poll.results(poll), poll}
  end
end
```

`alias QuickPoll.Poll`は、長いモジュール名を短く呼ぶための宣言です。この行より後では、`Poll`と書けば`QuickPoll.Poll`を指します。
`QuickPoll.`のような先頭の部分は、ほかのライブラリと名前が重ならないように付けています。毎回書くと長いので、ファイルの先頭で一度だけ宣言します。

Javaの`import`に近いものですが、ファイルを読み込む働きはありません。変わるのは、呼び名だけです。
この行を消しても、`QuickPoll.Poll.vote(...)`と毎回書けば、同じように動きます。
あとで出てくる`alias QuickPoll.{Poll, PollServer}`は、2行の`alias`を1行にまとめた形です。

`Poll.vote/3`が見つからないというエラーが出たら、`alias`を書き忘れて、別の`Poll`を探していないかを確かめてください。

投票を増やす役目は、`PollSupervisor`にまとめます。

<span class="listing-number">**サンプルコード12-5**　quick_poll/lib/quick_poll/poll_supervisor.ex</span>

```elixir
defmodule QuickPoll.PollSupervisor do
  @moduledoc """
  投票のプロセスを、必要になるたびに増やす。

  再起動の回数の上限を、ほかの投票と共有しないように、
  投票ごとに専用の監視役を挟む。
  """
  use DynamicSupervisor

  def start_link(_arg) do
    DynamicSupervisor.start_link(__MODULE__, nil, name: __MODULE__)
  end

  @impl true
  def init(nil), do: DynamicSupervisor.init(strategy: :one_for_one)

  def start_poll(id, server) do
    # 投票が正常に終わったら、専用の監視役も終わる
    children = [Supervisor.child_spec(server, significant: true)]
    opts = [strategy: :one_for_one, auto_shutdown: :any_significant]

    DynamicSupervisor.start_child(__MODULE__, %{
      id: id,
      type: :supervisor,
      restart: :temporary,
      start: {Supervisor, :start_link, [children, opts]}
    })
  end
end
```

`start_poll/2`が、投票ごとに専用の監視役を起動します。
`significant: true`と`auto_shutdown: :any_significant`は、「中のサーバーが正常に終わったら、監視役も一緒に終わる」という組み合わせの指定です。
これがないと、投票を終えたあとに、見張る相手のいない監視役だけが残ります。

### 使う側の入り口

最後は、`lib/quick_poll.ex`です。

<span class="listing-number">**サンプルコード12-5**　quick_poll/lib/quick_poll.ex</span>

```elixir
defmodule QuickPoll do
  @moduledoc "使う側が呼ぶ入り口。プロセスの探し方は、ここに隠す。"

  alias QuickPoll.{Poll, PollServer, PollSupervisor}

  def open(id, title, options) when is_binary(id) do
    with {:ok, poll} <- Poll.new(title, options),
         server = {PollServer, {name(id), poll}},
         {:ok, _} <- PollSupervisor.start_poll(id, server) do
      :ok
    else
      # 専用の監視役の中で起きた失敗として届く
      {:error, {:shutdown, {_, _, {:already_started, _pid}}}} ->
        {:error, :already_open}

      {:error, reason} ->
        {:error, reason}
    end
  end

  def vote(id, voter, option) do
    with {:ok, pid} <- find(id), do: PollServer.vote(pid, voter, option)
  end

  def results(id) do
    with {:ok, pid} <- find(id), do: {:ok, PollServer.results(pid)}
  end

  @doc "投票のプロセスを終わらせる。票も失われる。"
  def stop(id) do
    with {:ok, pid} <- find(id), do: GenServer.stop(pid)
  end

  def find(id) do
    case GenServer.whereis(name(id)) do
      nil -> {:error, :not_found}
      pid -> {:ok, pid}
    end
  end

  defp name(id), do: {:via, Registry, {QuickPoll.Registry, id}}
end
```

使う側は、`QuickPoll.vote("lunch", "花子", "寿司")`のように、idだけで呼び出せます。
プロセスも、台帳も、監視役も見えません。あとで作る画面も、この入り口だけを使います。

`find/1`で`GenServer.whereis/1`を使っているのは、プロセスが生きているかも確かめるためです。
`Registry.lookup/2`だけで探すと、終わった直後のプロセスを返すことがあります。
どちらを使っても、見つけてから呼び出すまでの、わずかな間に終わる場合は残ります。そのときは、呼び出した側が落ちて、失敗がわかります。

`open/3`の`else`にある`{:shutdown, {_, _, {:already_started, _pid}}}`は、見慣れない形です。
サーバーが起動できなかったという失敗が、専用の監視役を通って伝わるので、二重に包まれています。このような細かい形も、入り口で`:already_open`に変換し、外へは出しません。

動かしてみましょう。`examples/demo.exs`は、`mix run examples/demo.exs`で実行します。

<span class="listing-number">**サンプルコード12-5**　quick_poll/examples/demo.exs</span>

```elixir
Logger.configure(level: :none)

QuickPoll.open("lunch", "昼食", ["カレー", "寿司"])
QuickPoll.open("trip", "旅行", ["海", "山"])
QuickPoll.vote("lunch", "花子", "寿司")
QuickPoll.vote("trip", "太郎", "山")

again = QuickPoll.open("trip", "旅行", ["海", "山"])
IO.inspect(again, label: "同じidで開く")
IO.inspect(QuickPoll.vote("party", "花子", "鍋"), label: "無い投票")

# 昼食だけを、上限を超えるまで落とす
for _ <- 1..4 do
  with {:ok, pid} <- QuickPoll.find("lunch") do
    Process.exit(pid, :kill)
    Process.sleep(50)
  end
end

IO.inspect(QuickPoll.results("lunch"), label: "昼食")
IO.inspect(QuickPoll.results("trip"), label: "旅行")
```

実行結果：

```
同じidで開く: {:error, :already_open}
無い投票: {:error, :not_found}
昼食: {:error, :not_found}
旅行: {:ok, [{"山", 1}, {"海", 0}]}
```

昼食の投票は、4回落ちて上限を超え、見つからなくなりました。旅行の投票は、何事もなく続いています。
第1章の図で「1つの投票で問題が起きても、ほかの投票は影響を受けません」と説明したことが、確かめられました。

このプロジェクトには、テストも入れてあります。書き方は、第14章で説明します。

## Observerで動いているシステムを見る

監視ツリーは、動いているシステムから、いつでも読み取れます。
スーパーバイザーに子を尋ねて、表示してみます。

<span class="listing-number">**サンプルコード12-5**　quick_poll/examples/tree.exs</span>

```elixir
defmodule Tree do
  # 監視役に子を尋ね、段を下げながら表示する
  def print(supervisor, depth \\ 0) do
    for {id, pid, type, _} <- Supervisor.which_children(supervisor) do
      # 動的に増えた子は、idがないので種類だけを示す
      label = if id == :undefined, do: "投票ごとの監視役", else: inspect(id)
      IO.puts(String.duplicate("  ", depth) <> "#{label} [#{type}]")
      if type == :supervisor, do: print(pid, depth + 1)
    end
  end
end

QuickPoll.open("lunch", "昼食", ["カレー", "寿司"])
QuickPoll.open("trip", "旅行", ["海", "山"])

IO.puts("QuickPoll.Supervisor")
Tree.print(QuickPoll.Supervisor, 1)
```

実行結果：

```
QuickPoll.Supervisor
  QuickPoll.PollSupervisor [supervisor]
    投票ごとの監視役 [supervisor]
      QuickPoll.PollServer [worker]
    投票ごとの監視役 [supervisor]
      QuickPoll.PollServer [worker]
  QuickPoll.Registry [supervisor]
    QuickPoll.Registry.PIDPartition0 [worker]
```

コードに書いた一覧ではなく、いま実際に動いているプロセスです。
`Registry`も、内側に自分のプロセスを持つスーパーバイザーであることがわかります。

画面で眺めたいときは、Erlangに付属する**Observer**を使います。`iex -S mix`で起動し、次のように打ってください。

```elixir
for app <- [:wx, :runtime_tools, :observer] do
  Mix.ensure_application!(app)
end

:observer.start()
```

最初の3行は、`mix.exs`に書いていないErlangの部品を、一時的に使えるようにする手順です。
Observerの画面を開くには、画面の部品を含めてインストールされたErlangが必要です。`:observer.start()`がエラーになる場合は、上のスクリプトや、第21章で紹介するLiveDashboardを使ってください。

開いた画面では、次の3つのタブを見てみましょう。

- 「Applications」には、監視ツリーが図で表示される。プロセスを右クリックして終わらせると、すぐに置き換わる様子が見える
- 「Processes」には、すべてのプロセスが並ぶ。メモリや、たまったメッセージの数で並べ替えられる
- 「System」には、プロセスやアトムの数と、その上限が表示される

プロセスをダブルクリックすると、いまの状態や、リンクしている相手まで読めます。
プログラムを止めず、ログの行も足さずに、動いている中身をのぞけるのは、すべてがプロセスとメッセージでできているからです。

## つまずきやすいところ

### 監視ツリーの外に、プロセスを残さない

サーバーのなかから、別のプロセスを自分で起動したくなることがあります。
そのサーバーが終わったあと、起動した相手がどうなるかを確かめます。

<span class="listing-number">**サンプルコード12-6**　orphan.exs</span>

```elixir
defmodule Helper do
  use Agent

  def start_link(name), do: Agent.start_link(fn -> 0 end, name: name)
  def start(name), do: Agent.start(fn -> 0 end, name: name)
end

defmodule Poll do
  use GenServer

  def start_link(_), do: GenServer.start_link(__MODULE__, nil)

  # 監視役を通さずに、別のプロセスを起動している
  @impl true
  def init(_), do: Helper.start(:orphan)
end

defmodule Tree do
  use Supervisor

  def start_link(_), do: Supervisor.start_link(__MODULE__, nil)

  @impl true
  def init(_) do
    Supervisor.init([{Helper, :child}], strategy: :one_for_one)
  end
end

left? = fn name -> Process.whereis(name) != nil end

{:ok, poll} = Poll.start_link(nil)
GenServer.stop(poll)
IO.inspect(left?.(:orphan), label: "サーバーが自分で起動した相手が残るか")

{:ok, tree} = Tree.start_link(nil)
Supervisor.stop(tree)
IO.inspect(left?.(:child), label: "監視役の子が残るか")
```

実行結果：

```
サーバーが自分で起動した相手が残るか: true
監視役の子が残るか: false
```

`Poll`が`init/1`で起動した相手は、`Poll`が終わったあとも残りました。
見張る人も、止める人もいません。この状態で`Poll`を起動し直すと、同じ名前のプロセスがすでにいるので、起動に失敗します。

`start_link`にすれば解決しそうですが、十分ではありません。
第11章で見たとおり、リンクの相手は、正常に終わったときには一緒に終わりません。相手が残ったり、反対に、小さな失敗で親まで落ちたりします。

プロセスを起動する仕事は、スーパーバイザーに任せます。

| 起動したいもの | 使うもの |
|---|---|
| はじめから決まっている | `Supervisor`の子として並べる |
| 動いている間に増える | `DynamicSupervisor.start_child/2` |
| 1回で終わる仕事 | `Task.Supervisor`（第13章） |

### 起動したことと、準備ができたことは違う

`handle_continue/2`に時間のかかる準備を回すと、`init/1`はすぐに終わります。
そのため、次の子が起動した時点では、前の子の準備がまだ終わっていないことがあります。

「先に並べたから、もう使えるはずだ」と考えると、たまにしか起こらない不具合になります。
準備の途中で依頼が来たら、待ってもらうのか、`{:error, :not_ready}`を返すのかを、受け付ける側で決めておきましょう。
なお、`handle_continue/2`は、届いているほかのメッセージより先に実行されます。同じサーバーへの依頼なら、準備が終わってから処理されます。

## 本章のまとめ

本章では、必要になるたびに増えるプロセスを、名前と監視ツリーで管理しました。

- 利用者が決める名前は、アトムにせず、`Registry`で管理する
- `DynamicSupervisor`で、動いている間にプロセスを増やす
- 再起動の上限は兄弟で共有されるので、失敗を分けたい単位ごとに監視役を挟む
- 頼られるものを先に起動し、止めるときは逆の順に止まる
- アプリケーションは、監視ツリーを持ち、起動と停止ができる部品である

## 章末演習

本章の演習課題は、GitHubリポジトリに用意しています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/exercises/chapter12/`</span>。
実際に手を動かしてコードを確認しながら理解を深めてください。

### 次のステップ

GenServer以外の道具を加え、目的に合わせて選べるようにします。
基礎課題が完了したら、次の章に進みましょう。
