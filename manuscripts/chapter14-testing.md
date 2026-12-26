# <b>14章</b> <span>ExUnitによるテスト</span><small>並行に動くコードを確かめる</small>

## 本章の学習目標

- ExUnitで読みやすいテストを書ける
- プロセスを含むコードを、待ち時間に頼らずテストできる
- 差し替えられる境界を設けてテストできる

## 動き続けるものを、どうテストするのか

関数のテストは、引数を渡し、戻り値を確かめれば終わりです。
プロセスを含むコードには、それだけでは足りないところがあります。

- 締め切りの処理は、0.1秒後に別のプロセスで動く。いつ確かめればよいのか
- 落ちたサーバーが立て直されたことを、どう調べるのか
- 名前の付いたプロセスを、複数のテストで同時に使えるのか

答えの半分は、これまでの設計にあります。
QuickPollでは、難しい決まりを純粋な関数に集めてきました。その部分は、プロセスなしで確かめられます。
残りの、プロセスでなければ確かめられないところだけを、本章の道具で確かめます。

題材は、第12章のプロジェクトに、締め切りと、結果の通知を加えたものです。`sample-code/chapter14/14-01/quick_poll`にあります。

## ExUnitの基本

Elixirには、テストの道具である**ExUnit**が付属しています。ライブラリを追加する必要はありません。
まず、投票の決まりを確かめるテストです。

<span class="listing-number">**サンプルコード14-1**　quick_poll/test/quick_poll/poll_test.exs</span>

```elixir
defmodule QuickPoll.PollTest do
  use ExUnit.Case, async: true
  doctest QuickPoll.Poll

  alias QuickPoll.Poll

  setup do
    {:ok, poll} = Poll.new("昼食", ["カレー", "寿司"])
    %{poll: poll}
  end

  describe "vote/3" do
    test "無い選択肢は断る", %{poll: poll} do
      assert Poll.vote(poll, "花子", "ラーメン") ==
               {:error, :unknown_option}
    end

    test "締め切ったあとは断る", %{poll: poll} do
      closed = Poll.close(poll)
      assert Poll.vote(closed, "花子", "寿司") == {:error, :closed}
    end

    test "元の投票は変わらない", %{poll: poll} do
      {:ok, _new_poll} = Poll.vote(poll, "花子", "寿司")
      assert poll.votes == %{}
    end
  end
end
```

テストのファイルは`.exs`で、名前の最後を`_test.exs`にします。

- `use ExUnit.Case`で、`test`や`assert`などを使えるようにする
- `setup`は、テストの前に毎回動く。返したマップを、`%{poll: poll}`のように受け取れる
- `describe`は、同じ関数のテストをまとめる
- `doctest`は、第2章で見たとおり、説明に書いた例を確かめる

JUnitを知っている人なら、`setup`は`@BeforeEach`にあたります。
違うのは、準備した値の渡し方です。クラスの変数に入れるのではなく、引数として受け取ります。どのテストが何を使うかが、1行目を見ればわかります。

`assert`には、ふつうの式を書きます。`assertEquals`のような専用の関数を覚える必要はありません。
票数の期待値をわざと間違えて実行すると、次のように表示されます。

```
  1) test idで投票できる (QuickPollTest)
     test/quick_poll_test.exs:15
     Assertion with == failed
     code:  assert QuickPoll.results(id) == {:ok, [{"寿司", 2}, {"カレー", 0}]}
     left:  {:ok, [{"寿司", 1}, {"カレー", 0}]}
     right: {:ok, [{"寿司", 2}, {"カレー", 0}]}
```

`==`の左右の値が、それぞれ表示されました。端末では、違う部分に色も付きます。
ただの式を書いただけで、ここまで表示できるのは、`assert`がマクロだからです。しくみは第16章で説明します。

パターンマッチも使えます。
`assert {:ok, poll} = Poll.new("昼食", ["カレー", "寿司"])`と書くと、形を確かめながら、中の値を取り出せます。`==`と`=`の使い分けに注意してください。

よく使う実行のしかたを、まとめておきます。

| コマンド | 動作 |
|---|---|
| `mix test` | すべて実行する |
| `mix test test/quick_poll_test.exs:15` | その行のテストだけを実行する |
| `mix test --failed` | 前回失敗したものだけを実行する |
| `mix test --stale` | 変更に関係するものだけを実行する |

## プロセスをテストする

投票サーバーには、締め切りの時刻に動く処理があります。
テストの前に、本体のコードを見ておきましょう。第10章から変わったところだけを抜き出します。

<span class="listing-number">**サンプルコード14-1**　quick_poll/lib/quick_poll/poll_server.ex（抜粋）</span>

```elixir
  def init(opts) do
    if ms = opts[:close_after],
      do: Process.send_after(self(), :close, ms)

    notifier = opts[:notifier] || {QuickPoll.Notifier.Console, nil}
    {:ok, %{poll: Keyword.fetch!(opts, :poll), notifier: notifier}}
  end
```

<span class="listing-number">**サンプルコード14-1**　quick_poll/lib/quick_poll/poll_server.ex（抜粋）</span>

```elixir
  def handle_info(:close, state), do: {:noreply, close_poll(state)}

  # 2回目の締切では、何もしない
  defp close_poll(%{poll: %{status: :closed}} = state), do: state

  defp close_poll(state) do
    poll = Poll.close(state.poll)
    {module, arg} = state.notifier
    module.closed(poll, arg)
    %{state | poll: poll}
  end
```

締め切ると、`notifier`に入っているモジュールの`closed/2`を呼びます。
指定がなければ、画面に結果を出す`Console`が使われます。

この動きを確かめるテストが、次のファイルです。

<span class="listing-number">**サンプルコード14-1**　quick_poll/test/quick_poll/poll_server_test.exs</span>

```elixir
defmodule QuickPoll.PollServerTest do
  # 名前を付けずに起動するので、同時に実行しても混ざらない
  use ExUnit.Case, async: true

  alias QuickPoll.{Poll, PollServer}

  # 外へ知らせる代わりに、テストのプロセスへ送る実装
  defmodule TestNotifier do
    @behaviour QuickPoll.Notifier

    @impl true
    def closed(poll, test_pid) do
      send(test_pid, {:closed, Poll.results(poll)})
      :ok
    end
  end

  defp start_poll(opts \\ []) do
    {:ok, poll} = Poll.new("昼食", ["カレー", "寿司"])
    opts = [poll: poll, notifier: {TestNotifier, self()}] ++ opts
    start_supervised!({PollServer, opts})
  end

  test "100人が同時に投票しても、票は失われない" do
    server = start_poll()

    1..100
    |> Task.async_stream(&PollServer.vote(server, "user#{&1}", "寿司"))
    |> Enum.each(fn result -> assert result == {:ok, :ok} end)

    assert PollServer.results(server) == [{"寿司", 100}, {"カレー", 0}]
  end

  test "締切の時刻になると、結果を知らせる" do
    # 待ち時間を決め打ちせず、知らせが届くのを待つ
    server = start_poll(close_after: 10)
    assert_receive {:closed, [{"カレー", 0}, {"寿司", 0}]}
    assert PollServer.vote(server, "花子", "寿司") == {:error, :closed}
  end

  test "2回締め切っても、知らせは1回だけ" do
    server = start_poll()
    :ok = PollServer.close(server)
    :ok = PollServer.close(server)
    assert_received {:closed, _}
    refute_received {:closed, _}
  end
end
```

### テストごとに起動し、自動で片付ける

`start_supervised!/1`は、テスト専用のスーパーバイザーの下で、プロセスを起動します。
テストが終わると、プロセスが確実に止まってから、次のテストに進みます。
`PollServer.start_link/1`を直接呼ぶと、前のテストのプロセスが残っているうちに次が始まり、結果が混ざることがあります。

### 知らせが届くのを待つ

締め切りのテストでは、`assert_receive`を使いました。
パターンに合うメッセージが届くまで待ち、届いたらすぐに次へ進みます。既定では、0.1秒待っても届かなければ失敗です。待つ時間は、2番目の引数で延ばせます。

`assert_received`は待たずに、すでに届いているかだけを調べます。
`close/1`は`call`なので、戻ってきた時点で知らせは届いています。そのため、こちらで足ります。
反対の`refute_received`は、届いていないことを確かめます。

「0.01秒後に締め切るのだから、0.02秒眠ってから調べればよい」と考えたくなります。
その方法がなぜ危ないのか、300回ずつ試してみましょう。

<span class="listing-number">**サンプルコード14-2**　sleep_or_receive.exs</span>

```elixir
work = fn parent ->
  spawn(fn ->
    # かかる時間は、毎回少しずつ違う（1〜6ミリ秒）
    Process.sleep(Enum.random(1..6))
    send(parent, :done)
  end)
end

# 待つ時間を決めておき、そのあとで届いているかを見る
fixed = fn ->
  work.(self())
  Process.sleep(5)

  receive do
    :done -> :pass
  after
    0 -> :fail
  end
end

# 届くまで待つ。届かないときのために、上限だけを決める
until_done = fn ->
  work.(self())

  receive do
    :done -> :pass
  after
    1000 -> :fail
  end
end

# 1回ずつ別のプロセスで行い、残ったメッセージを混ぜない
trials = [{"5ミリ秒待つ", fixed}, {"届くまで待つ", until_done}]

for {label, trial} <- trials do
  results = for _ <- 1..300, do: Task.await(Task.async(trial))
  failed = Enum.count(results, &(&1 == :fail))
  IO.puts("#{label}: 300回のうち失敗#{failed}回（毎回変わる）")
end
```

実行結果：

```
5ミリ秒待つ: 300回のうち失敗116回（毎回変わる）
届くまで待つ: 300回のうち失敗0回（毎回変わる）
```

1〜6ミリ秒かかる仕事を、5ミリ秒だけ待って調べると、3割ほど失敗しました。
待つ時間を100ミリ秒に延ばせば、手元では通るようになります。しかし、混み合ったCIの機械では、いつか足りなくなります。余裕を持たせるほど、テスト全体も遅くなります。

届くまで待つ方法では、1度も失敗していません。終わった瞬間に進むので、待ち時間も最短です。
テストに`Process.sleep/1`を書きたくなったら、「何が起きるのを待っているのか」を考え、それを知らせてもらう方法を探してください。

### 落ちたことを確かめる

プロセスが終わったことは、第11章のモニターで確かめられます。
QuickPollのテストから、サーバーをわざと落とす関数を見てみます。

<span class="listing-number">**サンプルコード14-1**　quick_poll/test/quick_poll_test.exs（抜粋）</span>

```elixir
  # 強制終了し、終わったことを確かめてから戻る
  defp crash(id) do
    {:ok, pid} = find(id)
    ref = Process.monitor(pid)
    Process.exit(pid, :kill)
    assert_receive {:DOWN, ^ref, :process, ^pid, :killed}
    pid
  end
```

`{:DOWN, ...}`が届くまで待つので、「落としたつもりが、まだ生きていた」という取り違えが起こりません。

困るのは、立て直しのほうです。スーパーバイザーは、起動し直したことをメッセージで知らせてくれません。
このような場合だけ、条件が満たされるまで、短い間隔で確かめ直します。

<span class="listing-number">**サンプルコード14-1**　quick_poll/test/quick_poll_test.exs（抜粋）</span>

```elixir
  # 再起動の完了はメッセージで届かないので、短い間隔で確かめ直す
  defp wait_until(check, tries \\ 200)
  defp wait_until(_check, 0), do: flunk("待っても条件を満たさない")

  defp wait_until(check, tries) do
    unless check.() do
      Process.sleep(5)
      wait_until(check, tries - 1)
    end
  end
```

内側で`Process.sleep/1`を使っていますが、時間を決め打ちしているわけではありません。
条件を満たせばすぐに進み、いつまでも満たさなければ失敗として終わります。

これらを使って、「落ちたサーバーは立て直される」ことと、「1つの投票が落ち続けても、ほかの投票は無事」であることを確かめています。
監視ツリーの設計も、普通のコードと同じように、テストで守れるのです。

## テストを並行に実行する

`use ExUnit.Case, async: true`と書いたモジュールは、ほかのモジュールと同時に実行されます。
同じモジュールのなかのテストは、1つずつ順番に動きます。

値を共有しないElixirでは、多くのテストを、そのまま同時に実行できます。
妨げになるのは、全体で1つしかないものを、複数のテストが使う場合です。

<span class="listing-number">**サンプルコード14-3**　shared_name.exs</span>

```elixir
# わざと失敗させる実演なので、表示を止めて、件数だけを受け取る
ExUnit.start(autorun: false, formatters: [], seed: 0)

defmodule Counter do
  use Agent
  def start_link(opts), do: Agent.start_link(fn -> 0 end, opts)
end

defmodule Template do
  # 同じ内容のテストを、2つのモジュールに入れる
  defmacro __using__(opts) do
    quote do
      use ExUnit.Case, async: true

      test "カウンターを起動する" do
        start_supervised!({Counter, unquote(opts)})
        Process.sleep(50)
      end
    end
  end
end

defmodule SharedA, do: use(Template, name: Counter)
defmodule SharedB, do: use(Template, name: Counter)
%{failures: failures} = ExUnit.run()
IO.puts("名前を共有: 2件のうち、失敗#{failures}件")

defmodule SeparateA, do: use(Template, [])
defmodule SeparateB, do: use(Template, [])
%{failures: failures} = ExUnit.run([SeparateA, SeparateB])
IO.puts("名前なし: 2件のうち、失敗#{failures}件")
```

実行結果：

```
名前を共有: 2件のうち、失敗1件
名前なし: 2件のうち、失敗0件
```

2つのモジュールが、同時に`Counter`という名前で起動しようとして、片方が失敗しました。名前を付けなければ、両方とも成功します。

`async: true`にできないのは、次のようなものを変えるテストです。

- 名前が1つに決まっているプロセス
- `Application.put_env/3`で変える設定
- 環境変数、決まった場所のファイル

直し方は、2つあります。
1つは、名前を引数で受け取る作りにして、テストでは名前を付けないことです。`PollServer`は、この形にしました。
もう1つは、使うidをテストごとに変えることです。アプリケーション全体のテストでは、`System.unique_integer/1`で重ならないidを作っています。

<span class="listing-number">**サンプルコード14-1**　quick_poll/test/quick_poll_test.exs（抜粋）</span>

```elixir
  setup do
    id = "poll-#{System.unique_integer([:positive])}"
    :ok = QuickPoll.open(id, "昼食", ["カレー", "寿司"])
    on_exit(fn -> QuickPoll.stop(id) end)
    %{id: id}
  end
```

どうしても共有が避けられないモジュールは、`async: true`を付けずにおきます。何も書かなければ、1つずつ実行されます。

### 繰り返して、隠れた問題を見つける

並行に動くコードの不具合は、1回のテストでは現れないことがあります。
`mix test --repeat-until-failure 1000`は、失敗するまで、最大で1,000回繰り返すコマンドです。

実は、本書のQuickPollも、1回では通ったテストを繰り返して、本体の問題が2つ見つかりました。

- 再起動の上限を、すべての投票で共有していた。ある投票が落ち続けると、ほかの投票まで消えた
- `Registry.lookup/2`が、終わった直後のプロセスを返すことがあった

1つ目は、第12章で専用の監視役を挟んだ理由です。2つ目は、`GenServer.whereis/1`に変えて直しました。
ときどき失敗するテストを見つけたら、もう一度実行して済ませずに、理由を調べてください。テストではなく、本体が間違っていることもあります。

## 外部とのやり取りを差し替える

締め切りの通知は、いずれ外部のサービスへ送ります。テストのたびに、本物へ送るわけにはいきません。
そこで、第8章のビヘイビアを境界にします。

<span class="listing-number">**サンプルコード14-1**　quick_poll/lib/quick_poll/notifier.ex</span>

```elixir
defmodule QuickPoll.Notifier do
  @moduledoc """
  締め切った結果を、外へ知らせる約束。

  `{モジュール, 引数}`の組で渡す。引数には、宛先など実装ごとの値を入れる。
  """

  @callback closed(QuickPoll.Poll.t(), arg :: term()) :: :ok
end
```

本番では外部へ送る実装を、テストでは別の実装を渡します。
考え方は、インターフェイスを使った差し替えと同じです。

※ここではJavaで表現しますが、コンストラクターで部品を渡す書き方は、多くの言語で使われます。

<span class="listing-number">**サンプルコード14-1**　FakeNotifier.java</span>

```java
interface Notifier { void closed(String title); }

// テストのための実装。送る代わりに、呼ばれたことを覚える
class FakeNotifier implements Notifier {
    final List<String> titles = new ArrayList<>();

    public void closed(String title) { titles.add(title); }
}

class PollService {
    private final Notifier notifier;
    private boolean closed = false;

    PollService(Notifier notifier) { this.notifier = notifier; }

    void close() {
        if (closed) return;
        closed = true;
        notifier.closed("昼食");
    }
}

void main() {
    var fake = new FakeNotifier();
    var service = new PollService(fake);
    service.close();
    service.close();
    IO.println("知らせた回数: " + fake.titles.size());
}
```

実行結果：

```
知らせた回数: 1
```

テスト用の`FakeNotifier`は、呼ばれたことをリストに覚え、テストがあとからそのリストを調べます。
2回締め切っても、知らせたのは1回だけであることを確かめられました。

Elixirの`TestNotifier`は、覚える代わりに、テストのプロセスへメッセージを送ります。
`send(test_pid, {:closed, ...})`と書けば、別のプロセスで呼ばれても、テストの側は`assert_receive`で受け取れます。リストを共有して守る必要も、終わるのを待つ工夫も要りません。

`closed/2`の2番目の引数は、このために用意しました。
`{モジュール, 引数}`の組で渡すので、テストは自分のPIDを、本番の実装は送り先のURLを、同じ場所に入れられます。

### 差し替えすぎない

ライブラリを使えば、どんな関数でも偽物に置き換えられます。しかし、置き換えが増えるほど、テストは「この関数が、この順に呼ばれたか」を確かめるだけになっていきます。
中身を整理しただけでテストが落ち、本当の間違いは見逃す、という困った状態です。

次の順番で考えると、差し替えは少なくて済みます。

1. 計算を純粋な関数に分け、プロセスも差し替えもなしに確かめる
2. 自分で作ったプロセスは、本物を起動して確かめる
3. 外部のサービスのように、自分の手の届かないものだけを、ビヘイビアの境界で差し替える

差し替えた部分は、本物とずれる危険が残ります。
実際のサービスにつなぐ確認は、数を絞って、別に行いましょう。

## QuickPollを育てる

このプロジェクトで、13件のテストが、投票の決まりから監視ツリーまでを守っています。

```
Result: 13 passed (3 doctests, 10 tests)
```

| 守っていること | テスト |
|---|---|
| 投票の決まり | `poll_test.exs`。プロセスは使わない |
| 同時に投票しても、票が失われない | `poll_server_test.exs`。100人が同時に投票する |
| 締め切りの時刻と、通知の回数 | `poll_server_test.exs`。知らせを受け取って確かめる |
| 落ちたら立て直され、ほかの投票に影響しない | `quick_poll_test.exs`。わざと強制終了させる |

試しに、`poll_server.ex`の`close_poll/1`から、締め切り済みのときの節を消してみてください。
「2回締め切っても、知らせは1回だけ」のテストが失敗します。
テストが正しく見張っているかどうかは、わざと壊してみると確かめられます。

## 本章のまとめ

本章では、プロセスを含むコードを、確実にテストする方法を学びました。

- 難しい決まりは純粋な関数に集め、プロセスなしでテストする
- `start_supervised!/1`で起動し、`assert_receive`で知らせを待つ
- 時間を決めて眠るテストは、不安定で遅い
- 共有する名前や設定を避ければ、`async: true`で同時に実行できる
- 差し替えるのは、自分の手の届かないものとの境界だけにする

## 章末演習

本章の演習課題は、GitHubリポジトリに用意しています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/exercises/chapter14/`</span>。
実際に手を動かしてコードを確認しながら理解を深めてください。

### 次のステップ

コンパイラーと静的解析に、実行前の誤りを見つけてもらいます。
基礎課題が完了したら、次の章に進みましょう。
