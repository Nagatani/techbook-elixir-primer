# <b>19章</b> <span>LiveViewとPubSub</span><small>プロセスが画面を持つ</small>

## 本章の学習目標

- LiveViewの初回表示から接続、更新までの流れを説明できる
- PubSubで複数の画面を同時に更新できる
- 切断や異常終了のあとに、画面がどう戻るかを説明できる
- LiveViewに向く画面と向かない画面を判断できる

## リアルタイムの画面を、どこまでサーバーだけで作れるのか

誰かが投票したら、見ている全員の画面の数字が、その場で変わる。
このような画面を作るとき、多くの場合は、JavaScriptで画面側のアプリケーションを書き、サーバー側にAPIを用意します。
同じ投票のデータを、サーバーと画面の両方に持ち、ずれないように合わせるのが、手間のかかるところです。

**LiveView**は、画面の状態をサーバー側のプロセスに持たせます。
ブラウザーでの操作はサーバーに届き、サーバーが変わった部分だけを送り返します。画面のためのJavaScriptは、ほとんど書きません。

「利用者1人ごとに、サーバーで状態を持ち続ける」と聞くと、重そうに感じるでしょう。
それを支えているのが、第9章で見た、軽くて独立したプロセスです。

## LiveViewはプロセスである

投票の画面を開いたときの流れを、図にしました。

<figure>
<img src="images/diagrams/chapter19-liveview-flow.svg" alt="ブラウザーがHTTPで画面を開くと、完成したHTMLが返る。続いてWebSocketでつなぎ直し、LiveViewのプロセスが購読してから結果を読む。投票ボタンを押すと投票サーバーに依頼が渡り、結果が変わった知らせが全員のプロセスに届き、変わった部分だけがブラウザーに送られる">
<figcaption>投票の画面が開いてから、更新されるまで</figcaption>
</figure>

最初は、普通のHTTPで、完成したHTMLが返ります。検索エンジンにも読め、表示も速くなります。
そのあと、ブラウザーがWebSocketでつなぎ直し、その画面を受け持つプロセスが動き続けます。

このプロセスは、GenServerの仲間です。書く関数も、よく対応しています。

| GenServer | LiveView | 呼ばれるとき |
|---|---|---|
| `init/1` | `mount/3` | 画面が開いたとき |
| 状態 | `socket.assigns` | |
| `handle_call/3` | `handle_event/3` | ブラウザーで操作されたとき |
| `handle_info/2` | `handle_info/2` | ほかのプロセスからメッセージが届いたとき |
| 返事 | `render/1` | 状態が変わったとき |

QuickPollの投票画面を、順に読んでいきましょう。

<span class="listing-number">**サンプルコード19-1**　quick_poll/lib/quick_poll_web/live/poll_live_show.ex（抜粋）</span>

```elixir
  def mount(%{"id" => id}, %{"voter_id" => voter}, socket) do
    # mount は2回呼ばれる。購読するのは、つながったあとだけ。
    # 読む前に購読し、その間の更新を見落とさないようにする
    if connected?(socket), do: QuickPoll.subscribe(id)

    case QuickPoll.get(id) do
      {:ok, poll} ->
        {:ok,
         socket
         |> assign(id: id, voter: voter, page_title: poll.title)
         |> assign_poll(poll)}

      {:error, :not_found} ->
        socket = put_flash(socket, :error, "投票が見つかりません")
        {:ok, redirect(socket, to: ~p"/")}
    end
  end
```

`mount/3`は、URLの値、セッションの値、`socket`を受け取り、画面の状態を準備します。
`socket`は、Plugの`conn`にあたる構造体です。`assign/2`で値を入れ、新しい`socket`を返します。

図のとおり、`mount/3`は2回呼ばれます。最初のHTTPで1回、WebSocketでつながって1回です。
変化の知らせを受け取る必要があるのは2回目だけなので、`connected?/1`で確かめてから購読しています。

購読と読み込みの順番にも、意味があります。
先に読み込んでから購読すると、その間に入った票の知らせを、受け取り損ねます。先に購読しておけば、読み込みの間に入った票も、あとから知らせとして届きます。

次は、表示の部分です。

<span class="listing-number">**サンプルコード19-1**　quick_poll/lib/quick_poll_web/live/poll_live_show.ex（抜粋）</span>

```elixir
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <.header>
        {@poll.title}
        <:subtitle>{@total}票</:subtitle>
        <:actions>
          <.button :if={@poll.status == :open} phx-click="close">
            締め切る
          </.button>
        </:actions>
      </.header>

      <ul id="results">
        <li :for={{option, votes} <- @results} id={"option-#{option}"}>
          <.button
            phx-click="vote"
            phx-value-option={option}
            disabled={@poll.status == :closed}
          >
            {option}
          </.button>
          <span data-votes>{votes}</span>
          <span :if={@poll.votes[@voter] == option}>あなたの票</span>
        </li>
      </ul>

      <p :if={@poll.status == :closed}>この投票は締め切りました。</p>
    </Layouts.app>
    """
  end
```

第17章のテンプレートと、同じHEExです。
`phx-click="vote"`は、「押されたら、`vote`という名前の出来事をサーバーに送る」という指定です。`phx-value-option`に書いた値も、一緒に送られます。

`@results`のような値が変わると、LiveViewは、その値を使っている部分だけを計算し直し、違いだけをブラウザーに送ります。
どこが変わったかを、書く人が調べる必要はありません。値を変えれば、画面が付いてきます。

操作を受け取るのは、`handle_event/3`です。

<span class="listing-number">**サンプルコード19-1**　quick_poll/lib/quick_poll_web/live/poll_live_show.ex（抜粋）</span>

```elixir
  def handle_event("vote", %{"option" => option}, socket) do
    %{id: id, voter: voter} = socket.assigns

    case QuickPoll.vote(id, voter, option) do
      # 画面は、自分の票も含めて、知らせを受け取ったときに更新する
      :ok ->
        {:noreply, socket}

      {:error, :closed} ->
        {:noreply, put_flash(socket, :error, "締め切られました")}

      {:error, :unknown_option} ->
        {:noreply, put_flash(socket, :error, "その選択肢はありません")}
    end
  end
```

第17章で作った入り口の`QuickPoll.vote/3`を呼び、結果によって分けています。
成功したときに、画面の数字を増やしていないことに気付いたでしょうか。その理由は、このあと説明します。

ボタンを押せなくしてあっても、`{:error, :closed}`への備えは要ります。
締め切りと投票が、ほぼ同時に起こることがあります。また、ブラウザーから届くものは、開発者ツールなどで自由に作れます。画面で隠したから安全、とは考えないでください。

## フォームとイベント

投票を作る画面では、入力している途中で間違いを知らせます。

<span class="listing-number">**サンプルコード19-1**　quick_poll/lib/quick_poll_web/live/poll_live_new.ex</span>

```elixir
defmodule QuickPollWeb.PollLive.New do
  use QuickPollWeb, :live_view

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     assign(socket,
       page_title: "投票を作る",
       form: to_form(QuickPoll.change(), as: :poll)
     )}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <.header>投票を作る</.header>
      <.form
        for={@form}
        id="poll-form"
        phx-change="validate"
        phx-submit="save"
      >
        <.input field={@form[:title]} label="題名" />
        <.input
          field={@form[:options_text]}
          type="textarea"
          label="選択肢（1行に1つ）"
          rows="5"
        />
        <.button>作る</.button>
      </.form>
    </Layouts.app>
    """
  end

  @impl true
  def handle_event("validate", %{"poll" => params}, socket) do
    changeset = QuickPoll.change(params)
    # action を付けると、入力中でもエラーを表示する
    {:noreply,
     assign(socket,
       form: to_form(changeset, as: :poll, action: :validate)
     )}
  end

  def handle_event("save", %{"poll" => params}, socket) do
    case QuickPoll.create(params) do
      {:ok, poll} ->
        {:noreply, push_navigate(socket, to: ~p"/polls/#{poll.id}")}

      {:error, changeset} ->
        {:noreply, assign(socket, form: to_form(changeset, as: :poll))}
    end
  end
end
```

入力が変わるたびに`validate`が、送信すると`save`が、サーバーに届きます。
`validate`では、第18章の`QuickPoll.change/1`でチェンジセットを作り直し、`to_form/2`でフォームの形にして画面に渡すだけです。
チェンジセットは、入力した値と誤りの両方を持っているので、そのまま画面に表示できます。

検証の決まりを書いた場所は、`PollRecord.changeset/2`の1か所だけです。
画面で確かめる決まりと、保存するときに確かめる決まりが、食い違うことはありません。JavaScriptで同じ検証を書き直す必要もありません。

作成に成功すると、`push_navigate/2`で投票の画面に移ります。

## PubSubで全員の画面を更新する

花子の画面と太郎の画面は、別々のプロセスです。
花子の投票を太郎の画面に知らせるには、太郎の画面のプロセスにメッセージを送ればよいのですが、花子の画面は、ほかに誰が見ているのかを知りません。

このつながりを受け持つのが、**PubSub**です。
話題に名前を付け、関心のあるプロセスが購読します。話題に向けて発行すると、購読しているすべてのプロセスにメッセージが届きます。

LiveViewを使わない、小さな例で確かめます。

<span class="listing-number">**サンプルコード19-2**　quick_poll/examples/pubsub.exs</span>

```elixir
{:ok, _} = Application.ensure_all_started(:phoenix_pubsub)
children = [{Phoenix.PubSub, name: Demo}]
{:ok, _} = Supervisor.start_link(children, strategy: :one_for_one)

defmodule Screen do
  # 画面の代わりに、届いた知らせを親に伝えるプロセス
  def open(name, topic, parent) do
    spawn(fn ->
      :ok = Phoenix.PubSub.subscribe(Demo, topic)
      send(parent, {:ready, name})
      loop(name, parent)
    end)
  end

  defp loop(name, parent) do
    receive do
      {:votes, count} ->
        send(parent, "#{name}: #{count}票")
        loop(name, parent)
    end
  end
end

topics = [A: "poll:lunch", B: "poll:lunch", C: "poll:trip"]

screens =
  for {name, topic} <- topics do
    pid = Screen.open(name, topic, self())
    receive(do: ({:ready, ^name} -> pid))
  end

show = fn ->
  Process.sleep(50)
  {:messages, texts} = Process.info(self(), :messages)
  for text <- texts, do: receive(do: (^text -> text))
end

Phoenix.PubSub.broadcast(Demo, "poll:lunch", {:votes, 1})
IO.inspect(Enum.sort(show.()))

# 画面が落ちると、購読も消える。ほかの画面には影響しない
Process.exit(hd(screens), :kill)
Process.sleep(20)
Phoenix.PubSub.broadcast(Demo, "poll:lunch", {:votes, 2})
IO.inspect(show.())
```

実行結果：

```
["A: 1票", "B: 1票"]
["B: 2票"]
```

`poll:lunch`に発行した知らせは、同じ話題を購読していたAとBに届き、別の話題のCには届きませんでした。
画面Aを終わらせると、次の知らせはBだけに届きます。
購読をやめる処理は、どこにも書いていません。プロセスが終われば、購読も自動で消えます。第12章のRegistryと同じです。

### 1つずつ呼び出す方法との違い

登録しておいた相手を順に呼び出す、オブザーバーパターンと比べてみましょう。

※ここではJavaで表現しますが、コールバックを登録する書き方は、画面を扱う多くの言語で使われます。

<span class="listing-number">**サンプルコード19-1**　Listeners.java</span>

```java
interface Screen { void show(int votes); }

class Poll {
    private int votes = 0;
    private final List<Screen> screens = new CopyOnWriteArrayList<>();

    void subscribe(Screen screen) { screens.add(screen); }

    synchronized void vote() {
        votes++;
        // 登録された画面を、1つずつ呼び出す
        for (var screen : screens) screen.show(votes);
    }
}

void main() {
    var poll = new Poll();
    poll.subscribe(votes -> IO.println("画面A: " + votes + "票"));
    poll.subscribe(votes -> { throw new IllegalStateException("切断"); });
    poll.subscribe(votes -> IO.println("画面C: " + votes + "票"));
    try {
        poll.vote();
    } catch (IllegalStateException e) {
        IO.println("途中で止まった: " + e.getMessage());
    }
}
```

実行結果：

```
画面A: 1票
途中で止まった: 切断
```

2つ目の画面の処理が失敗したため、3つ目の画面には知らせが届きませんでした。
呼び出しが終わるのを待つので、時間のかかる画面が1つあれば、投票の処理そのものも遅れます。
実際のアプリでは、1つずつ`try`で囲み、別のスレッドに分け、切断された画面を一覧から外す処理を加えていくことになります。

PubSubでは、発行する側は、メッセージを送るだけです。
受け取った側で何が起きても、発行した側にも、ほかの画面にも影響しません。

### 投票から、全員の画面へ

QuickPollでは、投票サーバーが発行します。

<span class="listing-number">**サンプルコード19-2**　quick_poll/lib/quick_poll/poll_server.ex（抜粋）</span>

```elixir
  defp publish(state, poll) do
    Phoenix.PubSub.broadcast!(
      QuickPoll.PubSub,
      QuickPoll.topic(state.id),
      {:poll_updated, poll}
    )

    %{state | poll: poll}
  end
```

画面の側では、届いたメッセージを`handle_info/2`が受け取り、状態を入れ替えます。

<span class="listing-number">**サンプルコード19-2**　quick_poll/lib/quick_poll_web/live/poll_live_show.ex（抜粋）</span>

```elixir
  def handle_info({:poll_updated, poll}, socket),
    do: {:noreply, assign_poll(socket, poll)}

  # 名前を show にすると、CoreComponents から取り込んだ関数とぶつかる
  defp assign_poll(socket, poll) do
    votes = poll |> Poll.results() |> Map.new()
    results = Enum.map(poll.options, &{&1, votes[&1]})

    assign(socket,
      poll: poll,
      results: results,
      total: map_size(poll.votes)
    )
  end
```

`handle_event/3`で画面の数字を増やさなかったのは、投票した本人にも、この知らせが届くからです。
画面を変える道筋を1つにまとめておくと、「自分の画面だけ数字が違う」という不具合が起こりません。

知らせには、変わった部分ではなく、投票の全体を入れています。
途中の知らせを受け取り損ねても、次の知らせで正しい状態に戻れます。
選択肢が多く、人数も何万人になるなら、票の一覧は送らず、集計した結果だけを送るほうがよいでしょう。メッセージの中身は、受け取るプロセスの数だけコピーされるからです。

Phoenixの外で作ってきた部品が、ここですべてつながりました。
投票サーバーは画面のことを知らず、「変わった」と知らせるだけです。画面は、投票の決まりを知らず、届いた値を表示するだけです。

## 切断と復旧

電車がトンネルに入れば、接続は切れます。サーバーを更新するときも、一度は切れます。

接続が切れると、画面のプロセスは終わります。
ブラウザー側のプログラムは、間隔を空けながら、自動でつなぎ直しを試みます。つながると、新しいプロセスで`mount/3`から始まり、最新の投票を読み込みます。
切れている間の知らせは届きませんが、読み直すので、画面は正しい状態に戻ります。

画面のプロセスが例外で落ちたときも、同じ流れです。
1人の画面が落ちても、ほかの人の画面にも、投票サーバーにも影響しません。落ちた人の画面も、すぐに開き直されます。第11章の「落ちて、正しい初期状態からやり直す」が、画面でも成り立っています。

気を付けるのは、`socket.assigns`にだけ持っていた値が、そこで失われることです。

| 状態 | 復旧したあと |
|---|---|
| 投票の結果 | データベースから読み直すので、戻る |
| 書きかけのフォーム | ブラウザーに残っている値が送り直され、戻る |
| 並び順やタブの選択 | `assigns`だけに持っていると、消える |

フォームが戻るのは、`id`と`phx-change`を付けてあるときです。
並び順のような値は、URLに入れておきます。つなぎ直しても、ほかの人に画面を共有しても、同じ状態になります。

完成形のアプリを、2つのブラウザーで開いて試しました。フォームの入力中にサーバーを止めて、起動し直しても、書きかけの題名は残っていました。
`mix phx.server`を`Ctrl`+`C`で止め、もう一度起動して、自分の目でも確かめてみてください。

## LiveViewをテストする

画面の操作も、ブラウザーなしでテストできます。

<span class="listing-number">**サンプルコード19-3**　quick_poll/test/quick_poll_web/live/poll_live_test.exs（抜粋）</span>

```elixir
  test "1人の票が、開いている全員の画面に届く" do
    id = create_poll()

    # build_conn/0 ごとにセッションが別なので、別の人として扱われる
    {:ok, hanako, _} = live(build_conn(), ~p"/polls/#{id}")
    {:ok, taro, _} = live(build_conn(), ~p"/polls/#{id}")

    vote(hanako, "寿司")
    assert votes(taro, "寿司") =~ "1"
    refute render(taro) =~ "あなたの票"

    vote(taro, "寿司")
    assert votes(hanako, "寿司") =~ "2"
    assert render(taro) =~ "あなたの票"
  end
```

`live/2`が画面を開き、`render_click/1`がボタンを押します。
`build_conn/0`を2回呼んでいるので、花子と太郎は、別のブラウザーを使う別の人として扱われます。

`vote/2`と`votes/2`は、このテストのための短い補助の関数です。

<span class="listing-number">**サンプルコード19-3**　quick_poll/test/quick_poll_web/live/poll_live_test.exs（抜粋）</span>

```elixir
  defp vote(view, option),
    do: view |> element("#results button", option) |> render_click()

  defp votes(view, option),
    do: view |> element("#option-#{option} [data-votes]") |> render()
```

花子が押すと太郎の画面が変わる、という、このアプリでいちばん大切な動きが、数行で確かめられました。
画面もプロセスなので、テストは、プロセスにメッセージを送り、状態を尋ねているだけです。本物のブラウザーを起動しないので、何十件あってもすぐに終わります。

投票サーバーを強制終了させたあとも、同じ画面から投票を続けられることも、同じファイルで確かめています。

## LiveViewに向く画面、向かない画面

LiveViewは、操作のたびにサーバーとやり取りします。この性質が、向き不向きを決めます。

| 向いている | 向いていない |
|---|---|
| 管理画面、フォーム、検索 | 通信のない場所でも使うアプリ |
| 一覧や結果の、リアルタイムな更新 | 描画やゲームなど、指の動きにすぐ反応する画面 |
| 少人数で、画面とサーバーの両方を作る | スマートフォンのアプリと同じAPIを使いたい |

通信に時間がかかると、押してから変わるまでの遅れになります。
国内のサーバーなら気にならなくても、遠い国の利用者には、もたついて感じられます。

一部分だけ、地図やグラフのようなJavaScriptの部品を使うこともできます。
フックというしくみで、その部分だけをJavaScriptに任せ、ほかはLiveViewで作ります。

利用者1人につき、サーバーのメモリを使い続けることも忘れないでください。
大きな一覧を`assigns`に入れたままにすると、人数分だけ増えます。表示したら手元に残さない`stream/3`という書き方が用意されています。

## QuickPollを育てる

画面とPubSubがつながり、第1章で紹介した完成形になりました。
1つの票が通る道を、最後にたどっておきます。

1. ブラウザーで「寿司」を押すと、花子の画面のプロセスに届く
2. 画面が`QuickPoll.vote/3`を呼び、投票サーバーに頼む
3. 投票サーバーが、`Poll.vote/3`で決まりを確かめる
4. データベースに保存し、写しを更新する
5. PubSubで、変わったことを発行する
6. 開いているすべての画面のプロセスが受け取り、変わった部分だけをブラウザーに送る

どこか1つが落ちても、ほかは動き続け、落ちたところは正しい状態から始まります。
部品の1つひとつは、短い関数か、小さなプロセスです。特別な技術は、ひとつも使っていません。

このアプリは、1台のErlang VMのなかで動いています。
利用者が増えて、機械を2台にしたら、同じしくみのまま動くのでしょうか。次の章で確かめます。

## 本章のまとめ

本章では、画面をプロセスとして動かし、変化を全員に届けるしくみを学びました。

- LiveViewは、状態を持ち、操作とメッセージに応えるプロセスである
- `mount/3`は2回呼ばれる。つながってから購読し、そのあとで読み込む
- PubSubは、話題を購読しているプロセスすべてに、メッセージを届ける
- 切断や異常終了のあとは、`mount/3`からやり直し、正しい状態を読み直す
- 通信のない場所や、すぐに反応する必要のある画面には向かない

## 章末演習

本章の演習課題は、GitHubリポジトリに用意しています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/exercises/chapter19/`</span>。
実際に手を動かしてコードを確認しながら理解を深めてください。

### 次のステップ

完成したアプリケーションを、複数のノードにまたがって動かします。
基礎課題が完了したら、次の章に進みましょう。
