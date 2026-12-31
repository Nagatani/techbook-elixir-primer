# <b>17章</b> <span>PlugとPhoenixの基礎</span><small>リクエストも変換でつなぐ</small>

## 本章の学習目標

- PlugによるHTTP処理の流れを説明できる
- Phoenixのルーターからテンプレートまでの流れを追える
- 業務の処理をWebの層から分けて配置できる

## フレームワークは、これまでの考え方と別物なのか

Webのフレームワークには、独自の世界があるものです。
決められた場所にクラスを置き、決められた親クラスを継承すると、どこからか呼び出される。動きを追おうとすると、長い実行の記録のなかで迷子になる。そんな経験がある人もいるでしょう。

**Phoenix**は、Elixirでもっともよく使われているWebのフレームワークです。
独自の約束はありますが、中身は、これまでに学んだものでできています。

- リクエストの処理は、値を受け取り、変換した値を返す関数のつながり（第4章）
- サーバーは、監視ツリーの下で動くプロセス（第12章）
- `use`で始まる行は、マクロによるコードの追加（第16章）

本章では、いちばん内側にあるPlugから始めて、QuickPollの画面までを、1本の流れとしてたどります。

## Plugで流れを理解する

HTTPのリクエストを処理するとは、届いた情報から、返す情報を作ることです。
**Plug**は、この変換を表す約束です。リクエストとレスポンスの両方を持つ構造体`conn`を受け取り、変えた`conn`を返します。

次のコードでは、2つの処理をつなぎ、まず関数として、次に本物のサーバーで動かします。
`Bandit`は、Elixirで書かれたHTTPサーバーです。

<span class="listing-number">**サンプルコード17-1**　quick_poll/examples/plug_basics.exs</span>

```elixir
# Plugは、conn を受け取り、変えた conn を返す関数（第17章）
#
#   mix run --no-start examples/plug_basics.exs
# mix.exs に書いていないOTPの部品は、Mixがコードの検索先から外す。
# :httpc（HTTPクライアント）を試すあいだだけ、:inets を加える
Mix.ensure_application!(:inets)
{:ok, _} = Application.ensure_all_started([:bandit, :inets])
Logger.configure(level: :none)

defmodule Hello do
  use Plug.Builder

  # 上から順に conn が流れる
  plug :put_name
  plug :respond

  def put_name(conn, _opts) do
    conn = Plug.Conn.fetch_query_params(conn)
    assign(conn, :name, conn.query_params["name"] || "名無し")
  end

  # リクエストを受け持ったプロセスのpidも返す
  def respond(%{request_path: "/crash"}, _opts), do: raise("わざと失敗")

  def respond(conn, _opts) do
    send_resp(conn, 200, "#{conn.assigns.name}さん #{inspect(self())}")
  end
end

# サーバーがなくても、値として試せる
conn = Plug.Test.conn(:get, "/?name=hanako") |> Hello.call([])
IO.inspect({conn.status, conn.resp_body}, label: "関数として")

# 同じモジュールを、本物のサーバーで動かす。0番は、空いているポートの意味
{:ok, server} =
  Bandit.start_link(
    plug: Hello,
    port: 0,
    ip: :loopback,
    startup_log: false
  )

{:ok, {_ip, port}} = ThousandIsland.listener_info(server)

get = fn path ->
  # 接続を使い回さないようにして、1件ずつ別の接続にする
  request =
    {~c"http://127.0.0.1:#{port}#{path}", [{~c"connection", ~c"close"}]}

  {:ok, {{_, status, _}, _, body}} =
    :httpc.request(:get, request, [], body_format: :binary)

  {status, body}
end

IO.inspect(get.("/?name=taro"), label: "1件目")
IO.inspect(get.("/crash") |> elem(0), label: "失敗する依頼")
IO.inspect(get.("/?name=jiro"), label: "その次")
IO.inspect(Process.alive?(server), label: "サーバーは動いているか")
```

実行結果：

```
関数として: {200, "hanakoさん #PID<0.101.0>"}
1件目: {200, "taroさん #PID<0.556.0>"}
失敗する依頼: 500
その次: {200, "jiroさん #PID<0.560.0>"}
サーバーは動いているか: true
```

このファイルは、完成形のプロジェクト`sample-code/quick_poll/`のなかで、`mix run --no-start examples/plug_basics.exs`で動かします。
`--no-start`は、QuickPollのアプリケーションを起動せずに、スクリプトだけを動かす指定です。初めて使うときは、先に`mix setup`で準備しておいてください。

`plug :put_name`と`plug :respond`の行に注目してください。
`conn`が上から順に流れ、それぞれの関数を通って変わっていきます。`put_name/2`は、URLの`?name=`から名前を取り出し、`conn.assigns`という置き場所に入れました。`respond/2`が、それを使って返事を作ります。
`conn |> put_name([]) |> respond([])`と書くのと、同じ意味です。

表示の1行目は、サーバーを使わず、関数として呼んだ結果です。
値を受け取って値を返すだけなので、ブラウザーもサーバーもなしで、動きを確かめられます。

### ほかの言語の、前後に処理を挟むしくみと比べる

ログの記録やログインの確認を、本来の処理の前後に挟むしくみは、多くのフレームワークにあります。

※ここではJavaで表現しますが、ミドルウェアやフィルターと呼ばれるしくみは、多くの言語で同じ考え方をしています。

<span class="listing-number">**サンプルコード17-1**　Handlers.java</span>

```java
record Request(String path, Map<String, String> params) {}
record Response(int status, String body) {}

interface Handler { Response handle(Request request); }

// 次の処理を受け取り、前後に仕事を足した処理を返す
Handler withLog(Handler next) {
    return request -> {
        var response = next.handle(request);
        IO.println(request.path() + " -> " + response.status());
        return response;
    };
}

void main() {
    Handler hello = request -> {
        var name = request.params().getOrDefault("name", "名無し");
        return new Response(200, name + "さん");
    };
    var app = withLog(hello);
    var request = new Request("/", Map.of("name", "hanako"));
    IO.println(app.handle(request).body());
}
```

実行結果：

```
/ -> 200
hanakoさん
```

`withLog`は、次の処理を受け取り、前後に仕事を足した新しい処理を返します。
重ねるほど、入れ子が深くなります。途中で止めたいときは、`next.handle`を呼ばずに返事をします。

Plugは入れ子にせず、一列に並べます。
途中で止めたいときは、`halt(conn)`という関数で、「ここで終わり」の印を`conn`に付けます。印が付くと、後ろのPlugは動きません。
レスポンスを返したあとの仕事は、`register_before_send/2`で、送る直前に動く関数として登録しておきます。

### 1件の失敗が、ほかに広がらない

先ほどの実行結果には、もう1つ見どころがあります。
`/crash`への依頼では、わざと例外を起こしました。返ってきたのは500番のエラーです。それでも、次の依頼は、何事もなく処理されました。

受け持ったプロセスの番号が、依頼ごとに違うことにも注目してください。
接続ごとに別のプロセスが受け持つので、1つが落ちても、ほかの利用者には影響しません。
処理の途中のデータも、そのプロセスと一緒に消えます。後始末を書き忘れて、前の人の情報が次の人に見えてしまう、という事故も起こりにくくなります。

正確には、HTTP/1.1では接続ごとに、HTTP/2では依頼ごとに、プロセスが分かれます。
HTTP/1.1で接続を使い回すと、同じプロセスが、続けて複数の依頼を受け持ちます。`Process.put/2`のような、プロセスに付けた情報を次の依頼に残さないように気を付けてください。

## Phoenixプロジェクトの全体像

Phoenixのプロジェクトは、専用のコマンドで作ります。

```bash
mix archive.install hex phx_new
mix phx.new quick_poll --database sqlite3
```

1行目は、作成用のコマンドを手元に入れる手順で、最初の1回だけ行います。
2行目の`--database sqlite3`は、データベースにSQLiteを使う指定です。省略するとPostgreSQLになります。

たくさんのファイルが作られますが、よく触る場所は限られています。

| 場所 | 役割 |
|---|---|
| `lib/quick_poll/` | 業務の処理。画面のことを知らない |
| `lib/quick_poll_web/` | Webの処理。ルーター、画面、部品 |
| `lib/quick_poll_web/router.ex` | URLと処理の対応 |
| `config/` | 環境ごとの設定 |
| `priv/repo/migrations/` | データベースの表の変更の記録 |
| `test/` | テスト |

完成形の`sample-code/quick_poll/`は、このひな形に、これまでのQuickPollを組み込んだものです。
説明を短くするため、CSSやJavaScriptをまとめる道具は使わない構成にしています。
動かしてみましょう。

```bash
cd sample-code/quick_poll
mix setup
mix phx.server
```

`http://localhost:4000`を開くと、投票の一覧が表示されます。
投票を作り、別のブラウザーでも同じ画面を開いて、片方で投票してみてください。

### サーバーも、監視ツリーの一部

起動するものの一覧は、第12章と同じく`application.ex`にあります。

<span class="listing-number">**サンプルコード17-2**　quick_poll/lib/quick_poll/application.ex（抜粋）</span>

```elixir
    children = [
      QuickPollWeb.Telemetry,
      QuickPoll.Repo,
      {Ecto.Migrator,
       repos: Application.fetch_env!(:quick_poll, :ecto_repos),
       skip: skip_migrations?()},
      {DNSCluster, query: dns_query()},
      {Phoenix.PubSub, name: QuickPoll.PubSub},
      {Registry, keys: :unique, name: QuickPoll.Registry},
      {Task.Supervisor, name: QuickPoll.TaskSupervisor},
      {DynamicSupervisor, name: QuickPoll.PollSupervisor},
      # Start to serve requests, typically the last entry
      QuickPollWeb.Endpoint
    ]
```

上から順に、計測、データベース、投票の管理、最後に`QuickPollWeb.Endpoint`が起動します。
`Endpoint`が、HTTPの依頼を受け付けるWebサーバーです。頼る相手がすべてそろってから、受け付けを始めます。

Webサーバーのなかにアプリケーションを置くのではありません。
自分のアプリケーションが、部品の1つとしてWebサーバーを持っています。画面を持たないプログラムに、あとから画面を足すこともできます。

## ルーターから画面までを追う

一覧の画面が表示されるまでを、順にたどります。

### 入り口のEndpoint

届いた依頼は、まず`Endpoint`を通ります。ここも、Plugの列です。

<span class="listing-number">**サンプルコード17-2**　quick_poll/lib/quick_poll_web/endpoint.ex（抜粋）</span>

```elixir
  plug Plug.RequestId
  plug Plug.Telemetry, event_prefix: [:phoenix, :endpoint]

  plug Plug.Parsers,
    parsers: [:urlencoded, :multipart, :json],
    pass: ["*/*"],
    json_decoder: Phoenix.json_library()

  plug Plug.MethodOverride
  plug Plug.Head
  plug Plug.Session, @session_options
  plug QuickPollWeb.Router
```

依頼に番号を付け、時間を測り、フォームやJSONの中身を読み取り、セッションを用意します。
最後に、`Router`へ渡します。ルーターもまた、Plugの1つです。

### 行き先を決めるルーター

<span class="listing-number">**サンプルコード17-2**　quick_poll/lib/quick_poll_web/router.ex（抜粋）</span>

```elixir
  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {QuickPollWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug QuickPollWeb.VoterId
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", QuickPollWeb do
    pipe_through :browser

    # 普通のHTTPの画面（第17章）
    get "/", PollController, :index

    # つながり続ける画面（第19章）
    live "/polls/new", PollLive.New
    live "/polls/:id", PollLive.Show
  end

  scope "/api", QuickPollWeb do
    pipe_through :api

    get "/polls/:id", PollController, :show
```

`pipeline`は、いくつかのPlugをまとめて名前を付けたものです。
ブラウザー向けの`:browser`では、セッションを読み、ほかのサイトからの不正な送信を防ぎ、安全のためのヘッダーを付けます。JSON向けの`:api`には、それらは要りません。

`get "/", PollController, :index`は、「`/`へのGETは、`PollController`の`index/2`が処理する」という意味です。
`live`で始まる行は、第19章で説明します。

`:browser`の最後にある`QuickPollWeb.VoterId`は、自分で書いたPlugです。

<span class="listing-number">**サンプルコード17-2**　quick_poll/lib/quick_poll_web/voter_id.ex</span>

```elixir
defmodule QuickPollWeb.VoterId do
  @moduledoc """
  ブラウザーごとに、投票者のidをセッションに入れるPlug。

  ログインの代わりの簡単な方法で、別のブラウザーを使えばもう一度投票できる。
  """
  @behaviour Plug
  import Plug.Conn

  @impl true
  def init(opts), do: opts

  @impl true
  def call(conn, _opts) do
    if get_session(conn, :voter_id) do
      conn
    else
      put_session(conn, :voter_id, Ecto.UUID.generate())
    end
  end
end
```

`import Plug.Conn`は、`Plug.Conn`の関数を、モジュール名なしで呼べるようにします。
コードのなかの`get_session(conn, :voter_id)`は、`Plug.Conn.get_session(conn, :voter_id)`のことです。

第12章で見た`alias`は、モジュールの名前を短くするだけでした。`import`では、モジュール名そのものを書かなくなります。
短くなる代わりに、どのモジュールの関数なのかが、見ただけではわかりません。同じモジュールの関数を何度も使うときに限り、普段は`alias`を選びます。
見覚えのない関数が出てきたら、ファイルの先頭にある`import`か`use`を探してください。

モジュールとして書くPlugは、`init/1`と`call/2`の2つの関数を持ちます。`call/2`が、`conn`を受け取って返す本体です。
ブラウザーごとに番号を1つ作り、セッションに入れておきます。投票するときは、この番号を投票者として使います。

これはログインの代わりにはなりません。
別のブラウザーを使えば、もう一度投票できてしまいます。正式に公開するアプリで「1人1票」を守るには、利用者を確かめるしくみが必要です。Phoenixには、`mix phx.gen.auth`という、ログイン機能のひな形を作るコマンドが用意されています。

### 値を集めるコントローラー

<span class="listing-number">**サンプルコード17-2**　quick_poll/lib/quick_poll_web/controllers/poll_controller.ex</span>

```elixir
defmodule QuickPollWeb.PollController do
  use QuickPollWeb, :controller

  def index(conn, _params) do
    render(conn, :index, polls: QuickPoll.list_recent())
  end

  # URLから来る値は、文字列のキーで届く
  def show(conn, %{"id" => id}) do
    case QuickPoll.get(id) do
      {:ok, poll} ->
        results =
          for {label, votes} <- QuickPoll.Poll.results(poll),
              do: %{label: label, votes: votes}

        json(conn, %{
          title: poll.title,
          status: poll.status,
          results: results
        })

      {:error, :not_found} ->
        conn |> put_status(:not_found) |> json(%{error: "not_found"})
    end
  end
end
```

`index/2`は、投票の一覧をデータベースから取り出し、`index`という名前の画面に渡します。
コントローラーも、`conn`を受け取り、変えた`conn`を返す関数です。クラスではないので、受け取った値を保存しておく場所はありません。

`show/2`は、JSONを返します。
引数の`%{"id" => id}`は、URLの`/api/polls/:id`の部分です。キーが、アトムではなく文字列であることに注意してください。
外から来た名前をアトムにすると、第12章で見たとおり、アトムが増え続ける危険があります。そのため、URLやフォームの値は、必ず文字列のキーで届きます。`%{id: id}`と書くと合わず、エラーになります。

見つからないときは、`{:error, :not_found}`を、404番の返事に変えています。
業務の処理は理由だけを返し、HTTPの番号に直すのはWebの層。第7章で分けた役割が、ここで生きています。

### 画面を組み立てるテンプレート

<span class="listing-number">**サンプルコード17-2**　quick_poll/lib/quick_poll_web/controllers/poll_html/index.html.heex</span>

```html
<Layouts.app flash={@flash}>
  <.header>
    投票の一覧
    <:actions>
      <.button navigate={~p"/polls/new"}>投票を作る</.button>
    </:actions>
  </.header>

  <p :if={@polls == []}>まだ投票がありません。</p>
  <ul>
    <li :for={poll <- @polls}>
      <.link href={~p"/polls/#{poll.id}"}>{poll.title}</.link>
      <.status status={poll.status} />
    </li>
  </ul>
</Layouts.app>
```

`HEEx`は、HTMLにElixirの式を埋め込む書き方です。

| 書き方 | 意味 |
|---|---|
| `{poll.title}` | 値を表示する |
| `@polls` | コントローラーから渡された値 |
| `:for={poll <- @polls}` | 要素を繰り返す |
| `:if={@polls == []}` | 条件が成り立つときだけ表示する |
| `<.status ... />` | 自分で作った部品を呼び出す |

題名に`<script>`のようなHTMLが書かれていても、文字として表示されます。埋め込んだ値は、自動で安全な形に変換されるからです。
開くタグと閉じるタグが対応していないと、コンパイルのときにエラーになります。

`~p"/polls/#{poll.id}"`は、ルーターに書いたURLと照らし合わせるための書き方です。
存在しないURLを書くと、コンパイルのときに警告されます。リンク切れを、公開する前に見つけられます。

`<.status>`の正体は、関数です。

<span class="listing-number">**サンプルコード17-2**　quick_poll/lib/quick_poll_web/controllers/poll_html.ex</span>

```elixir
defmodule QuickPollWeb.PollHTML do
  use QuickPollWeb, :html

  embed_templates "poll_html/*"

  attr :status, :atom, required: true

  def status(assigns) do
    ~H"""
    <span class="badge">{label(@status)}</span>
    """
  end

  defp label(:open), do: "受付中"
  defp label(:closed), do: "締切"
end
```

`assigns`というマップを受け取り、`~H`で書いたHTMLを返します。これを**関数コンポーネント**と呼びます。
`attr`は、受け取る項目の宣言です。渡し忘れると、コンパイルのときに警告されます。

画面の部品も、値を受け取って値を返す関数です。状態を持つクラスを作る必要はありません。

## コンテキストで境界を作る

コントローラーのなかで、データベースやプロセスを直接触っていないことに気付いたでしょうか。
呼んでいるのは、`QuickPoll.list_recent()`と`QuickPoll.get(id)`だけです。

<span class="listing-number">**サンプルコード17-2**　quick_poll/lib/quick_poll.ex（抜粋）</span>

```elixir
  defdelegate change(attrs \\ %{}), to: Store
  defdelegate create(attrs), to: Store
  defdelegate list_recent(), to: Store

  def get(id), do: with_server(id, &{:ok, PollServer.get(&1)})
```

`QuickPoll`は、第12章で作った入り口のモジュールを、データベースに対応させたものです。
`defdelegate`は、「この関数は、別のモジュールの同じ名前の関数に任せる」という書き方です。

Phoenixでは、このような業務の入り口になるモジュールを**コンテキスト**と呼びます。
特別な継承や登録は要りません。ただのモジュールです。大切なのは、次の約束です。

- Webの層は、コンテキストの関数だけを呼ぶ
- コンテキストは、`conn`もHTMLも知らない

こうしておくと、同じ関数を、画面からもJSONのAPIからも、IExからも呼べます。
実際、`index`の画面と`show`のJSONは、見せ方は違っても、同じ入り口を使っています。
プロジェクトが大きくなったら、`Accounts`や`Billing`のように、業務のまとまりごとにコンテキストを分けていきます。

## QuickPollを育てる

ここまで、完成形のコードを、一覧の画面の流れに沿って読んできました。
手を動かして確かめるために、次の変更を試してみてください。

1. `mix phx.server`を動かしたまま、`index.html.heex`の「まだ投票がありません。」を別の文に変えて保存する
2. ブラウザーに戻る。読み込み直さなくても、画面が変わっている
3. `poll_html.ex`の`label/1`で、「受付中」を別の言葉に変える
4. `http://localhost:4000/api/polls/`のあとに、投票のURLにあるidを付けて開き、JSONを見る

開発中は、保存したファイルがその場でコンパイルされ、画面が更新されます。

テストも読んでみましょう。画面の確認も、`conn`を渡して、返ってきた`conn`を調べるだけです。

<span class="listing-number">**サンプルコード17-2**　quick_poll/test/quick_poll_web/controllers/poll_controller_test.exs（抜粋）</span>

```elixir
  test "題名のHTMLは、そのまま実行されない", %{conn: conn} do
    create_poll("<script>alert(1)</script>")
    html = conn |> get(~p"/") |> html_response(200)
    refute html =~ "<script>alert(1)"
    assert html =~ "&lt;script&gt;alert(1)"
  end
```

`=~`は、左の文字列に、右の文字列が含まれるかを調べます。`refute`は`assert`の逆で、偽になることを確かめます。
題名に`<script>`を入れた投票を作り、そのまま実行される形で画面に出ていないことを確かめています。
本物のブラウザーもHTTPの通信も使わないので、短い時間で終わります。

一覧には、データベースに保存された投票が並んでいます。
次の章では、`QuickPoll.list_recent()`の向こう側にある、データベースの扱いを見ていきます。

## 本章のまとめ

本章では、Phoenixが、変換のつながりとプロセスでできていることを確かめました。

- Plugは、`conn`を受け取り、変えた`conn`を返す
- 依頼は別々のプロセスで処理され、1件の失敗はほかに広がらない
- Endpoint、ルーター、コントローラー、テンプレートの順に、値が流れる
- 外から来る値は、文字列のキーで届く
- 業務の処理はコンテキストに置き、Webの層からはその関数だけを呼ぶ

## 章末演習

本章の演習課題は、GitHubリポジトリに用意しています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/exercises/chapter17/`</span>。
実際に手を動かしてコードを確認しながら理解を深めてください。

### 次のステップ

投票の内容をデータベースに保存し、再起動しても失われないようにします。
基礎課題が完了したら、次の章に進みましょう。
