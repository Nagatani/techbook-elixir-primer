# <b>10章</b> <span>GenServerで状態を持つ</span><small>オブジェクトに代わる、生きたサーバー</small>

## 本章の学習目標

- 自作の待ち受けの処理から、GenServerへの流れを説明できる
- `call`と`cast`を使い分けられる
- 純粋な関数とプロセスの責務を分けて設計できる

## 変わり続ける状態は、結局どこに置くのか

第9章では、`receive`と再帰で、状態を持つプロセスを作りました。
カウンター、在庫、投票と、同じような待ち受けの処理を3回書いています。

- メッセージを受け取り、次の状態で自分を呼び直す
- 目印を付けて依頼し、同じ目印の付いた返事を待つ

題材によって変わるのは、依頼をどう処理するかだけです。
Erlangの開発者たちも、同じ繰り返しに気付きました。共通部分をまとめ、長い運用で見つかった問題への対策を組み込んだ部品が、**GenServer**です。名前は、汎用のサーバー（generic server）を縮めたものです。

本章では、共通部分を自分で切り出してから、本物のGenServerに置き換えます。
後半では、GenServerを使わないほうがよい場面も、時間を測って確かめます。

## サーバーの共通部分を取り出す

`MiniServer`に共通部分を、`Counter`にカウンターだけの部分を分けて書きます。

<span class="listing-number">**サンプルコード10-1**　mini_server.exs</span>

```elixir
defmodule MiniServer do
  # どんなサーバーにも共通する部分
  def start(module, arg) do
    spawn(fn -> loop(module, module.init(arg)) end)
  end

  def call(pid, request) do
    ref = make_ref()
    send(pid, {self(), ref, request})

    receive do
      {^ref, reply} -> reply
    end
  end

  defp loop(module, state) do
    receive do
      {from, ref, request} ->
        {reply, new_state} = module.handle_call(request, state)
        send(from, {ref, reply})
        loop(module, new_state)
    end
  end
end

defmodule Counter do
  # カウンターだけに必要な部分
  def init(count), do: count

  def handle_call({:add, n}, count), do: {:ok, count + n}
  def handle_call(:value, count), do: {count, count}
end

pid = MiniServer.start(Counter, 0)
MiniServer.call(pid, {:add, 2})
MiniServer.call(pid, {:add, 3})
IO.puts("合計: #{MiniServer.call(pid, :value)}")
```

実行結果：

```
合計: 5
```

`MiniServer`には、カウンターのことが何も書かれていません。
`module.handle_call(request, state)`のところで、`module`に入っている`Counter`の関数を呼び出しています。第8章で見たとおり、モジュール名は値なので、引数として渡せます。

`Counter`からは、`spawn`も`send`も`receive`も消えました。
残ったのは、依頼と今の状態を受け取り、返事と次の状態を返す関数だけです。引数と戻り値だけで動くので、プロセスを起動しなくても試せます。

処理の流れは`MiniServer`が決め、`Counter`は求められた関数だけを用意する。
この分担は、第8章のビヘイビアそのものです。GenServerも、同じ形をしています。

## GenServerの基本形

`MiniServer`を、本物のGenServerに置き換えます。

<span class="listing-number">**サンプルコード10-2**　counter.exs</span>

```elixir
defmodule Counter do
  use GenServer

  # 使う側が呼ぶ関数（呼び出した側のプロセスで動く）
  def start_link(count), do: GenServer.start_link(__MODULE__, count)
  def add(pid, n), do: GenServer.call(pid, {:add, n})
  def value(pid), do: GenServer.call(pid, :value)

  # コールバック（サーバーのプロセスで動く）
  @impl true
  def init(count), do: {:ok, count}

  @impl true
  def handle_call({:add, n}, _from, count) do
    {:reply, :ok, count + n}
  end

  def handle_call(:value, _from, count) do
    {:reply, count, count}
  end
end

{:ok, pid} = Counter.start_link(0)
Counter.add(pid, 2)
Counter.add(pid, 3)
IO.puts("合計: #{Counter.value(pid)}")
```

実行結果：

```
合計: 5
```

`use GenServer`で、このモジュールがGenServerの約束に従うことを宣言します。
決められた名前の関数を用意しておくと、GenServerが必要なときに呼び出します。このような関数を**コールバック**と呼びます。

| コールバック | 呼ばれるとき | 主な戻り値 |
|---|---|---|
| `init/1` | 起動したとき | `{:ok, 状態}` |
| `handle_call/3` | `GenServer.call/2`で頼まれたとき | `{:reply, 返事, 次の状態}` |
| `handle_cast/2` | `GenServer.cast/2`で頼まれたとき | `{:noreply, 次の状態}` |
| `handle_info/2` | それ以外のメッセージが届いたとき | `{:noreply, 次の状態}` |

どの戻り値にも、次の状態が入っています。

### 戻り値は、GenServerへの指示書

`handle_call/3`の戻り値は、依頼した側ではなく、GenServerが受け取ります。

<figure>
<img src="images/diagrams/chapter10-call-flow.svg" alt="頼む側のプロセスがGenServer.callで依頼を送ると、サーバーのプロセスで動くGenServerの共通部分が受け取り、自分の書いたhandle_callを呼ぶ。handle_callは返事と次の状態を共通部分に返し、共通部分が返事だけを頼んだ側に送る">
<figcaption>1回のcallで行き来するもの</figcaption>
</figure>

`{:reply, 返事, 次の状態}`は、「この返事を依頼した人に送り、この状態を次の依頼まで持っていてください」という指示です。
依頼した側に届くのは、2番目の値だけです。

サンプルコード10-2で送った3つの依頼を、順に追ってみましょう。

| 依頼 | いまの状態 | 戻り値 | 届く返事 | 次の状態 |
|---|---|---|---|---|
| `{:add, 2}` | `0` | `{:reply, :ok, 2}` | `:ok` | `2` |
| `{:add, 3}` | `2` | `{:reply, :ok, 5}` | `:ok` | `5` |
| `:value` | `5` | `{:reply, 5, 5}` | `5` | `5` |

右端の「次の状態」が、1つ下の行の「いまの状態」になっています。
「変数がどこにもないのに、合計はどこに残っているのか」という疑問の答えが、これです。GenServerが預かり、次の依頼のときに、3番目の引数として渡してくれます。第9章で書いた`loop/1`の呼び出しが、GenServerの内側に隠れたのです。

`:value`の戻り値に`count`が2回出てくるのは、書き間違いではありません。1つ目は返事、2つ目は次の状態です。値が同じでも、行き先が違います。

なぜ、返事と状態を別々に書かせるのでしょうか。
依頼した側に見せたいものと、サーバーが覚えておくものは、同じとは限らないからです。`{:add, 2}`への返事は`:ok`だけで、合計は見せていません。
手間は増えますが、状態が変わる場所は、必ず戻り値に現れます。変更を探すときは、戻り値だけを見れば済みます。

### 次の状態を渡し忘れると

1か所だけ変えて、壊してみます。`{:add, n}`の節の戻り値を、次のようにしました。

```elixir
{:reply, :ok, count}
```

`{:add, 2}`と`{:add, 3}`を送ったあと、合計はいくつになるでしょうか。先ほどの表の「次の状態」を書き直しながら、予想してください。

```
合計: 0
```

エラーにはならず、依頼した側には`:ok`も届きます。それでも、何も足されていません。
「いまの状態を、そのまま持っていてください」と指示したからです。`count`が自動で変わることは、ありません。

今回は、コンパイラーが`variable "n" is unused`（変数`n`が使われていない）と警告してくれました。受け取った数を使っていないことが、手がかりになります。
「返事は来るのに、状態が変わらない」ときは、戻り値の最後の値を確かめてください。

### 残りの引数

`handle_call/3`の2番目の引数は、依頼した側の情報です。あとから返事をするような特別な場面で使います。ここでは使わないので、`_from`としています。

### 1つのモジュールに、2つのプロセスのコードがある

`Counter`のコードは、前半と後半で動く場所が違います。

`Counter.add(pid, 2)`を呼ぶと、`add/2`の中身は、呼び出した側のプロセスで動きます。
続いて`GenServer.call/2`が依頼を送り、返事が届くまで待ちます。
`handle_call/3`のほうは、サーバーのプロセスで動きます。

同じファイルに書いてあるので、普通の関数の呼び出しのように見えてしまいます。慣れないうちは、コメントで区切っておくとよいでしょう。
重い計算を前半に書けば、頼んだ側の時間を使います。後半に書けば、サーバーの時間を使い、ほかの依頼も待たせます。

使う側のコードに`GenServer.call(pid, {:add, 2})`と直接書いても、動きは同じです。
それでも`add/2`のような関数を用意するのは、メッセージの形をモジュールのなかに隠すためです。

### オブジェクトと、どこが似ていて、どこが違うのか

状態を持ち、公開された関数を通してだけ操作できる。そう聞くと、オブジェクトによく似ています。
近いのは、専用のスレッドを1本持ったオブジェクトです。

※ここではJavaで表現しますが、処理を1列に並べて実行するしくみのある言語なら、同じように作れます。

<span class="listing-number">**サンプルコード10-2**　CounterService.java</span>

```java
class CounterService implements AutoCloseable {
    private int count = 0;
    // 依頼は1本のスレッドが、届いた順に処理する
    private final ExecutorService worker =
        Executors.newSingleThreadExecutor();

    void add(int n) throws Exception {
        worker.submit(() -> { count += n; }).get();
    }

    int value() throws Exception {
        return worker.submit(() -> count).get();
    }

    public void close() { worker.close(); }
}

void main() throws Exception {
    try (var counter = new CounterService()) {
        counter.add(2);
        counter.add(3);
        IO.println("合計: " + counter.value());
    }
}
```

実行結果：

```
合計: 5
```

`count`を読み書きするのは、`worker`の1本のスレッドだけです。
どのスレッドから`add`を呼んでも、処理は順番に行われるので、ロックは要りません。考え方は、GenServerと同じです。

違いは、守り方の強さと、そのあとに用意されているものにあります。

| 比べる点 | 専用のスレッドを持つJavaのクラス | GenServer |
|---|---|---|
| 状態を守るもの | 必ず`worker`を通すという、書く人の約束 | メモリが分かれていて、直接は触れない |
| 渡した値 | 参照を渡すと、あとから書き換えられる | コピーなので、影響を受けない |
| 途中で例外が起きたとき | スレッドは続き、`count`はそのときの値のまま残る | プロセスごと終わり、監視役に任せられる（第11章） |
| 中の様子を調べる | 自分で用意する | 共通の道具で、状態やたまった依頼を調べられる |

### Erlangの部品を使っている

`GenServer`は、Erlangの`gen_server`という部品を、Elixirから使いやすく包んだものです。
そのため、エラーの表示には`gen_server.erl`というファイル名がよく出てきます。自分のコードを呼び出している、土台の側の行です。

`handle_call/3`などの名前や、`{:reply, ...}`という戻り値の形も、`gen_server`が決めたものです。
Erlangの文書やコードに同じ名前が出てきたら、いま学んだことが、そのまま通じます。第22章で、両方を並べて読みます。

### 動いているサーバーの状態を見る

先ほどの表の最後の行は、IExで試せます。
`:sys.get_state(pid)`と打つと、動いているGenServerの状態が表示されます。開発中に調べるためのもので、プログラムから使うものではありません。

## 自分から動くサーバー

GenServerは、頼まれるのを待つだけではありません。
自分宛てのメッセージを予約しておけば、時間がたったときに動けます。

<span class="listing-number">**サンプルコード10-3**　reminder.exs</span>

```elixir
defmodule Reminder do
  use GenServer

  def start_link(ms), do: GenServer.start_link(__MODULE__, ms)
  def rest(pid), do: GenServer.cast(pid, :rest)

  @impl true
  def init(ms) do
    schedule(ms)
    {:ok, %{ms: ms, count: 0, resting: false}}
  end

  # 返事をしない依頼
  @impl true
  def handle_cast(:rest, state), do: {:noreply, %{state | resting: true}}

  # GenServerの関数を通さずに届いたメッセージ
  @impl true
  def handle_info(:tick, %{resting: true} = state) do
    IO.puts("休憩中なので、もう知らせない")
    {:noreply, state}
  end

  def handle_info(:tick, state) do
    IO.puts("#{state.count + 1}回目の知らせ")
    schedule(state.ms)
    {:noreply, %{state | count: state.count + 1}}
  end

  defp schedule(ms), do: Process.send_after(self(), :tick, ms)
end

{:ok, pid} = Reminder.start_link(100)
Process.sleep(250)
Reminder.rest(pid)
Process.sleep(100)
```

実行結果：

```
1回目の知らせ
2回目の知らせ
休憩中なので、もう知らせない
```

`Process.send_after(self(), :tick, 100)`は、100ミリ秒後に、自分へ`:tick`を送る予約です。
`GenServer.call/2`も`cast/2`も通さずに届くメッセージなので、`handle_info/2`が受け取ります。処理の最後に次の予約をするので、繰り返しになります。

`Process.sleep/1`を使って、サーバーのなかで100ミリ秒ずつ眠らせてはいけません。眠っている間、ほかの依頼に答えられなくなります。
予約する方法なら、待っている間も、`rest/1`のような依頼を受け取れます。

`handle_info/2`には、予想していないメッセージが届くこともあります。
`handle_info/2`を1つも書いていなければ、届いたメッセージはログに記録されて捨てられます。
自分で書いたときは、どの節にも合わないメッセージが届くと、サーバーが落ちます。外からのメッセージを受けるサーバーでは、最後に、記録だけして状態を変えない節を置いておきます。

## callとcastの選び方

`call`は返事を待ち、`cast`は待ちません。
`cast`のほうが速く、呼び出す側を待たせないので、つい選びたくなります。

1件に1ミリ秒かかる記録係に、1,000件を頼んで比べます。

<span class="listing-number">**サンプルコード10-4**　mailbox.exs</span>

```elixir
defmodule SlowLogger do
  use GenServer

  def start_link, do: GenServer.start_link(__MODULE__, 0)
  def log_cast(pid, text), do: GenServer.cast(pid, {:log, text})
  def log_call(pid, text), do: GenServer.call(pid, {:log, text})

  @impl true
  def init(count), do: {:ok, count}

  @impl true
  def handle_cast({:log, _text}, count) do
    # 1件に1ミリ秒かかる処理
    Process.sleep(1)
    {:noreply, count + 1}
  end

  @impl true
  def handle_call({:log, _text}, _from, count) do
    Process.sleep(1)
    {:reply, :ok, count + 1}
  end
end

report = fn label, pid, work ->
  {time, _} = :timer.tc(fn -> Enum.each(1..1000, work) end)
  info = Process.info(pid, [:message_queue_len, :memory])

  IO.puts("#{label}: 送る側の時間 #{div(time, 1000)}ミリ秒")
  IO.puts("  たまったメッセージ #{info[:message_queue_len]}通")
  IO.puts("  メモリ #{div(info[:memory], 1024)}KB")
end

{:ok, a} = SlowLogger.start_link()
report.("cast", a, fn n -> SlowLogger.log_cast(a, "message #{n}") end)

{:ok, b} = SlowLogger.start_link()
report.("call", b, fn n -> SlowLogger.log_call(b, "message #{n}") end)
```

実行結果：

```
cast: 送る側の時間 0ミリ秒
  たまったメッセージ 999通
  メモリ 165KB
call: 送る側の時間 2200ミリ秒
  たまったメッセージ 0通
  メモリ 8KB
```

`cast`で頼んだ側は、一瞬で終わりました。しかし、仕事はなくなっていません。
999通が、サーバーのメールボックスにたまっています。頼むほうが処理より速い状態が続くと、たまる量に限りはなく、いずれメモリを使い切ります。

`call`で頼んだ側は、1件ずつ処理が終わるのを待ちました。
時間はかかりますが、サーバーにはたまりません。返事を待つことが、頼む側への自然なブレーキになっています。

`cast`には、もう1つ弱点があります。
相手がいなくても、処理の途中で落ちても、`:ok`が返ります。失敗に気付く方法がありません。

迷ったら`call`を使ってください。
`cast`が合うのは、なくなっても困らず、頼む回数も限られている依頼です。画面を更新するきっかけや、計測値の記録などが当てはまります。
締め切りや支払いのように、受け付けたことを確かめたいものは、返事の値が`:ok`だけでも`call`にします。

### 時間切れになっても、仕事は続いている

`GenServer.call/2`が待つのは、5秒までです。それを過ぎると、呼び出した側が落ちます。
待つ時間は、3番目の引数で変えられます。

<span class="listing-number">**サンプルコード10-5**　timeout.exs</span>

```elixir
defmodule Kitchen do
  use GenServer

  def start_link, do: GenServer.start_link(__MODULE__, 0)
  def count(pid), do: GenServer.call(pid, :count)

  def cook(pid) do
    # 100ミリ秒だけ待つ。省略すると5秒
    GenServer.call(pid, :cook, 100)
  catch
    :exit, {:timeout, _call} -> {:error, :timeout}
  end

  @impl true
  def init(count), do: {:ok, count}

  @impl true
  def handle_call(:cook, _from, count) do
    # 300ミリ秒かかる仕事
    Process.sleep(300)
    {:reply, :ok, count + 1}
  end

  def handle_call(:count, _from, count), do: {:reply, count, count}
end

{:ok, pid} = Kitchen.start_link()
IO.inspect(Kitchen.cook(pid), label: "注文")
IO.inspect(Kitchen.count(pid), label: "できた料理")
```

実行結果：

```
注文: {:error, :timeout}
できた料理: 1
```

100ミリ秒で待つのをやめたので、注文した側の結果は`{:error, :timeout}`です。
ところが、料理は1つできていました。
時間切れは、頼んだ側が待つのをやめただけです。依頼は取り消されず、サーバーは最後まで処理します。

「失敗したようだから、もう一度頼もう」と考えると、料理が2つできてしまいます。
HTTPで外部のサービスを呼ぶときの時間切れと、同じ問題です。やり直す前に結果を確かめるか、2回届いても1回分にする工夫が要ります。
投票では、同じ人の2回目の票が選び直しになるので、もう一度頼んでも票は増えません。

時間切れは、例外ではなく、プロセスを終わらせる合図として起こります。そのため、`rescue`ではなく、`catch`と`:exit`の組で受け止めました。
ここでは動きを見るために書きましたが、普段は書きません。
時間切れは、サーバーが詰まっているという知らせです。落として、原因を調べられるようにしておくほうが、隠すよりも安全です。

### 互いに待つと、動けなくなる

`handle_call/3`のなかから、別のGenServerに`call`することもできます。
ただし、AがBの返事を待ち、同時にBがAの返事を待つと、どちらも進めません。5秒後に、時間切れで落ちます。
ロックで起こるデッドロックと同じ形です。

自分自身に`call`したときは、GenServerが気付いて、すぐに落とします。
サーバーのなかで同じ処理を使いたいときは、`call`せずに、共通の関数に分けて呼び出してください。

依頼の向きを一方向にそろえておくと、待ち合いは起こりません。
「画面が投票に頼む」と決めたら、投票から画面へは、返事を待たないメッセージで知らせます。

## GenServerにする前に

クラスに慣れていると、`Cart`も`PriceCalculator`も`UserService`も、すべてGenServerにしたくなります。
Elixirを学び始めた人に、特に多い設計の誤りです。何が起こるかを測ってみましょう。

1回に100ミリ秒かかる税込み価格の計算を、10人が同時に頼みます。

<span class="listing-number">**サンプルコード10-6**　price_server.exs</span>

```elixir
defmodule PriceServer do
  # オブジェクトのつもりで、計算をGenServerに入れた例
  use GenServer

  def start_link, do: GenServer.start_link(__MODULE__, nil)
  def with_tax(pid, price), do: GenServer.call(pid, {:with_tax, price})

  @impl true
  def init(nil), do: {:ok, nil}

  @impl true
  def handle_call({:with_tax, price}, _from, state),
    do: {:reply, Price.with_tax(price), state}
end

defmodule Price do
  def with_tax(price) do
    # 時間のかかる計算の代わり
    Process.sleep(100)
    div(price * 110, 100)
  end
end

measure = fn label, work ->
  {time, _} =
    :timer.tc(fn ->
      1..10
      |> Enum.map(fn n -> Task.async(fn -> work.(n * 100) end) end)
      |> Task.await_many()
    end)

  IO.puts("#{label}: #{div(time, 1000)}ミリ秒")
end

{:ok, pid} = PriceServer.start_link()
measure.("GenServerに依頼", &PriceServer.with_tax(pid, &1))
measure.("関数を直接呼ぶ", &Price.with_tax/1)
```

実行結果：

```
GenServerに依頼: 1011ミリ秒
関数を直接呼ぶ: 101ミリ秒
```

GenServerに頼むと、10倍の時間がかかりました。
1つのプロセスは、依頼を1つずつ処理します。計算に使う状態は何もないのに、全員が1列に並ばされたのです。
関数を直接呼べば、10人がそれぞれのプロセスで計算するので、列はできません。

オブジェクト指向のクラスは、データと処理をまとめる、コードの整理の単位です。
Elixirで、コードを整理するのはモジュールです。プロセスは、実行のしかたを決める単位です。
プロセスを作るのは、次のような性質が必要なときに限りましょう。

- 変わっていく状態を、複数の利用者が共有する
- 依頼の順番を、1列にそろえたい
- 失敗を、ほかから切り離したい
- 待ち時間のある仕事を、同時に進めたい

どれにも当てはまらないなら、関数と構造体で足ります。

### 計算は関数に、受け渡しはGenServerに

GenServerが必要なときも、計算そのものは、普通のモジュールの関数に置きます。
コールバックに書くのは、次の3つだけにします。

1. 依頼から、必要な値を取り出す
2. 純粋な関数を呼ぶ
3. 結果から、返事と次の状態を決める

こうしておくと、難しい条件は、プロセスなしのテストで確かめられます。
同じ計算を、画面、コマンド、別のサーバーから使い回すこともできます。
コールバックが20行を超えたら、関数に分けられないかを考えるきっかけにしてください。

## QuickPollを育てる

投票1件を、1つのGenServerで動かします。計算は、これまでどおり`Poll`に任せます。
少し長いので、1つのファイルを3つに分けて見ていきます。

まず、投票と集計です。

<span class="listing-number">**サンプルコード10-7**　poll_server.exs（抜粋）</span>

```elixir
Code.require_file("poll.ex", __DIR__)

defmodule PollServer do
  use GenServer

  def start_link(poll), do: GenServer.start_link(__MODULE__, poll)

  def vote(pid, voter, option),
    do: GenServer.call(pid, {:vote, voter, option})

  def results(pid), do: GenServer.call(pid, :results)
  def close_after(pid, ms), do: GenServer.cast(pid, {:close_after, ms})

  @impl true
  def init(poll), do: {:ok, poll}

  @impl true
  def handle_call({:vote, voter, option}, _from, poll) do
    case Poll.vote(poll, voter, option) do
      {:ok, new_poll} -> {:reply, :ok, new_poll}
      error -> {:reply, error, poll}
    end
  end

  def handle_call(:results, _from, poll) do
    {:reply, Poll.results(poll), poll}
  end
```

`handle_call/3`の1つ目の節は、先ほどの3つの手順のとおりです。
依頼から投票者と選択肢を取り出し、`Poll.vote/3`を呼び、結果によって次の状態を決めます。

| `Poll.vote/3`の結果 | 返事 | 次の状態 |
|---|---|---|
| `{:ok, new_poll}` | `:ok` | 票の入った`new_poll` |
| `{:error, 理由}` | `{:error, 理由}` | 元のままの`poll` |

断られたときに元の`poll`を渡すのは、「何も変えないで」という指示です。

次は、締め切りの予約です。

<span class="listing-number">**サンプルコード10-7**　poll_server.exs（抜粋）</span>

```elixir
  @impl true
  def handle_cast({:close_after, ms}, poll) do
    Process.send_after(self(), :close, ms)
    {:noreply, poll}
  end

  # 自分で予約したメッセージが届いたら、締め切る
  @impl true
  def handle_info(:close, poll), do: {:noreply, Poll.close(poll)}
end
```

`close_after/2`は、返事の要らない予約なので`cast`にしました。
`handle_cast/2`は予約をするだけで、投票の状態は変えません。時間がたつと`:close`が届き、`handle_info/2`が投票を締め切ります。

最後に、締め切りの前とあとで投票してみます。

<span class="listing-number">**サンプルコード10-7**　poll_server.exs（抜粋）</span>

```elixir
{:ok, poll} = Poll.new("昼食", ["カレー", "寿司"])
{:ok, pid} = PollServer.start_link(poll)

IO.inspect(PollServer.vote(pid, "花子", "カレー"), label: "投票")
PollServer.close_after(pid, 50)
Process.sleep(100)
IO.inspect(PollServer.vote(pid, "太郎", "寿司"), label: "締切後の投票")
IO.inspect(PollServer.results(pid), label: "結果")
```

実行結果：

```
投票: :ok
締切後の投票: {:error, :closed}
結果: [{"カレー", 1}, {"寿司", 0}]
```

締め切りの後に届いた太郎の票は、`Poll`が断りました。
同時に届いた票と締め切りも、メールボックスで1列に並びます。「締め切りの処理の途中に票が入る」という状況は、起こりません。

第9章で挙げた弱点を、見直してみましょう。

| 弱点 | GenServerにした結果 |
|---|---|
| 相手が落ちていても、理由がわからない | 相手がいなければ、待たずに終了理由付きで失敗する |
| 知らない形のメッセージがたまり続ける | `handle_info/2`が取り出し、記録して捨てる |
| 繰り返しや返事の処理を、毎回書く | GenServerが受け持つ |
| 落ちたプロセスを、誰も立て直さない | まだ残っている |

最後の1つが、次の章の主題です。

## つまずきやすいところ

### コールバックの戻り値は、誰に渡しているのか

**コールバック**という言葉から、「処理が終わったときに、結果を受け取る関数」を思い浮かべた人もいるでしょう。JavaScriptでは、よくそう使います。
GenServerでは、向きが反対です。「決められたときに、GenServerから呼び出してもらう関数」を指します。

呼び出したのがGenServerなので、戻り値を受け取るのもGenServerです。
次の状態を渡し忘れたときは、エラーになりませんでした。では、指示の形そのものを間違えると、何が起こるでしょうか。

<span class="listing-number">**サンプルコード10-8**　return_values.exs</span>

```elixir
Logger.configure(level: :none)

defmodule Desk do
  use GenServer

  def start, do: GenServer.start(__MODULE__, 0)

  @impl true
  def init(count), do: {:ok, count}

  # 正しい形。返事と、次の状態を、GenServerに伝える
  @impl true
  def handle_call(:good, _from, count), do: {:reply, :ok, count + 1}

  # 返事だけを返してしまった
  def handle_call(:only_reply, _from, _count), do: :ok

  # 「返事はしない」と伝えてしまった
  def handle_call(:no_reply, _from, count), do: {:noreply, count}
end

ask = fn request ->
  {:ok, pid} = Desk.start()

  try do
    GenServer.call(pid, request, 100)
  catch
    :exit, {reason, _call} -> {:caller_exit, reason}
  end
  |> IO.inspect(label: inspect(request))

  IO.puts("  サーバーは生きているか: #{Process.alive?(pid)}")
end

ask.(:good)
ask.(:only_reply)
ask.(:no_reply)
```

実行結果：

```
:good: :ok
  サーバーは生きているか: true
:only_reply: {:caller_exit, {:bad_return_value, :ok}}
  サーバーは生きているか: false
:no_reply: {:caller_exit, :timeout}
  サーバーは生きているか: true
```

`GenServer.start/2`は、呼び出した側とリンクしない起動のしかたです。サーバーが落ちたあとも調べられるように使いました。

`:only_reply`では、普通の関数のつもりで、返事の`:ok`だけを返しました。
GenServerには、次の状態がわかりません。`:bad_return_value`（戻り値の形が正しくない）という理由で、サーバーが落ちました。
理由の後ろにある`:ok`が、実際に返してしまった値です。

`:no_reply`では、`{:noreply, count}`を返しました。
「返事はしない」という正しい指示なので、サーバーは動き続けています。困るのは、頼んだ側です。来ない返事を待ち続け、時間切れになりました。
あとから`GenServer.reply/2`で返事をするつもりがなければ、`handle_call/3`では`:reply`を使います。

うまく動かないときは、次の順に確かめてください。

| 症状 | 確かめること |
|---|---|
| `:bad_return_value`で落ちる | すべての分岐が、`{:reply, ...}`の形で終わっているか |
| いつも時間切れになる | `:noreply`を返していないか。途中で時間のかかる処理をしていないか |
| 状態が変わらない | 新しい値を作っただけで、戻り値に元の状態を書いていないか |
| `FunctionClauseError`で落ちる | 送った依頼の形と、受け取る節のパターンが同じか |

## 本章のまとめ

本章では、状態を持つプロセスの定番であるGenServerを学びました。

- 共通の処理はGenServerが受け持ち、依頼への答え方だけをコールバックに書く
- 迷ったら`call`を使う。返事を待つことが、頼む側のブレーキになる
- 時間切れになっても、頼んだ仕事は取り消されない
- 計算は純粋な関数に置き、GenServerは状態の受け渡しに徹する
- 状態の共有や失敗の隔離が要らなければ、プロセスにせず関数で書く
- コールバックの戻り値は、GenServerへの指示である。次の状態は、必ず自分で渡す

## 章末演習

本章の演習課題は、GitHubリポジトリに用意しています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/exercises/chapter10/`</span>。
実際に手を動かしてコードを確認しながら理解を深めてください。

### 次のステップ

プロセスが落ちたときに、自動で立て直すしくみを学びます。
基礎課題が完了したら、次の章に進みましょう。
