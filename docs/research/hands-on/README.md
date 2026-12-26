# 動かして理解する：JavaからElixirへ

Javaがわかる人が、Elixirの考え方を自分の手で確かめるための教材です。8題あり、順に進める構成です。Javaのコードは比べて理解するためのもので、書籍には載せません。

## 準備

- Java 25（25.0.2で確認。`javac`は不要で、`java ファイル名`でそのまま動く）
- Elixir 1.18以降（1.18.4と1.20.5で確認）

すべて、このディレクトリに移動してから実行します。

```bash
cd docs/research/hands-on
```

## 進め方

1. コードを読み、**結果を予想してから**実行する
2. 予想と違ったところを、解説で確かめる
3. 「変えてみる」で、自分でコードを書き換える

文法の細かい点は、わからなくても先に進んで構いません。最初に、次の5つだけ知っておくと読みやすくなります。

| Elixir | 読み方 |
|---|---|
| `:ok` | アトム。名前だけを持つ値。Javaの列挙型の定数に近い |
| `{:ok, 1}` | タプル。決まった数の値の組 |
| `%{a: 1}` | マップ。`Map.of("a", 1)`に近い |
| `fn n -> n * 2 end`、`&(&1 * 2)` | 無名関数。`n -> n * 2`と同じ。呼び出しは`f.(3)`と点を付ける |
| `a \|> f(b)` | `f(a, b)`と同じ。左の値を第1引数に渡す |

載せている時間は、8コアのMacで測った例です。環境によって変わります。

## 1. 変わらない値（3章）

### 予想する

Elixirの`original`に`"Elixir"`は入るか。`show.()`は1と2のどちらを返すか。`Enum.each`のあと、`total`はいくつか。

### コード

Java（[Immutability.java](01-immutability/Immutability.java)）

```java
import java.util.ArrayList;
import java.util.List;

public class Immutability {
    public static void main(String[] args) {
        List<String> original = new ArrayList<>(List.of("Java", "Kotlin"));
        List<String> shared = original; // 同じリストを指す
        shared.add("Elixir");
        System.out.println("original: " + original);

        int total = 0;
        for (int n : List.of(1, 2, 3)) {
            total += n; // 外側の変数を書き換える
        }
        System.out.println("total: " + total);
    }
}
```

Elixir（[immutability.exs](01-immutability/immutability.exs)）

```elixir
original = ["Java", "Kotlin"]
added = ["Elixir" | original]
IO.inspect(original, label: "original")
IO.inspect(added, label: "added")

# 関数は、作られた時点の値を覚えている
x = 1
show = fn -> x end
x = 2
IO.puts("x: #{x}, show.(): #{show.()}")

# Javaの癖で書いた、うまくいかない合計（警告が出る）
total = 0
Enum.each([1, 2, 3], fn n -> total = total + n end)
IO.puts("Enum.each: #{total}")

# 結果を値として受け取る
IO.puts(
  "Enum.reduce: #{Enum.reduce([1, 2, 3], 0, fn n, acc -> acc + n end)}"
)
```

### 実行する

```bash
java 01-immutability/Immutability.java
elixir 01-immutability/immutability.exs
```

<details><summary>結果</summary>

```
# Java
original: [Java, Kotlin, Elixir]
total: 6
# Elixir（この前に、使われない変数totalの警告が出る）
original: ["Java", "Kotlin"]
added: ["Elixir", "Java", "Kotlin"]
x: 2, show.(): 1
Enum.each: 0
Enum.reduce: 6
```

</details>

<details><summary>解説</summary>

Javaの`shared`は、`original`と同じリストを指しています。そのため、片方に足すともう片方も変わります。Elixirの`added`は新しいリストで、`original`はそのままです。

`x = 2`は、`x`という名前を新しい値に付け直しただけです。`show`は、作られた時点の値である1を覚えています。

`Enum.each`の中の`total = total + n`は、関数の中だけで有効な、別の`total`を作っています。外には伝わりません。Elixirでは、変えた結果を値として受け取ります。それが`Enum.reduce`です。

</details>

### 変えてみる

- `Enum.reduce`を使って、合計ではなく最大値を求める
- Javaの`for`文を`List.of(1, 2, 3).forEach(n -> total += n)`に変え、Javaのコンパイラーが何と言うかを見る

## 2. パターンマッチ（3、4章）

### 予想する

Javaから`Cash`の`case`を消すと何が起こるか。Elixirから`:cash`の節を消すとどうか。

### コード

Java（[PatternMatching.java](02-pattern-matching/PatternMatching.java)）

```java
// シールインターフェイスとレコードパターンを使った場合分け
public class PatternMatching {
    sealed interface Payment permits Card, Cash {}
    record Card(String brand, int amount) implements Payment {}
    record Cash(int amount) implements Payment {}

    static String describe(Payment payment) {
        return switch (payment) {
            case Card(var brand, var amount) when amount >= 10_000 ->
                brand + "で高額の支払い: " + amount + "円";
            case Card(var brand, var amount) -> brand + ": " + amount + "円";
            case Cash(var amount) -> "現金: " + amount + "円";
            // defaultは不要。漏れがあればコンパイルエラーになる
        };
    }

    public static void main(String[] args) {
        System.out.println(describe(new Card("VISA", 12_000)));
        System.out.println(describe(new Card("JCB", 500)));
        System.out.println(describe(new Cash(300)));
    }
}
```

Elixir（[pattern_matching.exs](02-pattern-matching/pattern_matching.exs)）

```elixir
defmodule Payment do
  def describe({:card, brand, amount}) when amount >= 10_000 do
    "#{brand}で高額の支払い: #{amount}円"
  end

  def describe({:card, brand, amount}), do: "#{brand}: #{amount}円"
  def describe({:cash, amount}), do: "現金: #{amount}円"
end

IO.puts(Payment.describe({:card, "VISA", 12_000}))
IO.puts(Payment.describe({:card, "JCB", 500}))
IO.puts(Payment.describe({:cash, 300}))

# どの節にも合わない値は、実行時のエラーになる
unknown = List.to_tuple([:point, 100])

try do
  Payment.describe(unknown)
rescue
  e in FunctionClauseError -> IO.puts("エラー: #{e.function}/#{e.arity}")
end
```

### 実行する

```bash
java 02-pattern-matching/PatternMatching.java
elixir 02-pattern-matching/pattern_matching.exs
```

<details><summary>結果</summary>

```
# Java、Elixirとも
VISAで高額の支払い: 12000円
JCB: 500円
現金: 300円
# Elixirだけ
エラー: describe/1
```

</details>

<details><summary>解説</summary>

2つのコードはよく似ています。パターンマッチはJavaにもあるので、珍しいものと身構える必要はありません。Elixirでは、場合分けが関数の定義そのものになり、上から順に試されます。

違うのは、漏れの見つけ方です。Javaのシールインターフェイスは、漏れをコンパイルエラーにします。Elixirでは、実行して初めて`FunctionClauseError`になります。ただしElixir 1.20は、`Payment.describe({:point, 100})`のように、確実に合わない呼び出しをモジュールの中に書くと警告します。このスクリプトでは、警告を避けて実行時のエラーを見せるため、`List.to_tuple/1`で値を作っています。

</details>

### 変えてみる

- Elixirの1番目と2番目の節を入れ替え、結果と警告を見る
- ポイント払いの`{:point, amount}`を両方の言語に足し、変更した場所の数を比べる

## 3. データの形と失敗（6、7章）

### 予想する

300円を引き出したあと、元の`account`の残高はいくらか。1,000円の口座から600円を2回引き出すと、何が返るか。

### コード

Java（[BankAccount.java](03-modeling-and-errors/BankAccount.java)）

```java
public class BankAccount {
    static class InsufficientFundsException extends RuntimeException {}

    private int balance;

    BankAccount(int balance) {
        this.balance = balance;
    }

    void withdraw(int amount) {
        if (amount > balance) throw new InsufficientFundsException();
        balance -= amount; // 自分自身を書き換える
    }

    public static void main(String[] args) {
        BankAccount account = new BankAccount(1000);
        account.withdraw(300);
        System.out.println("残高: " + account.balance);
        try {
            account.withdraw(5000);
        } catch (InsufficientFundsException e) {
            System.out.println("残高不足");
        }
    }
}
```

Elixir（[bank_account.exs](03-modeling-and-errors/bank_account.exs)）

```elixir
defmodule BankAccount do
  defstruct balance: 0

  def new(balance), do: %BankAccount{balance: balance}

  def withdraw(%BankAccount{balance: balance} = account, amount) do
    if amount > balance do
      {:error, :insufficient_funds}
    else
      {:ok, %{account | balance: balance - amount}}
    end
  end
end

account = BankAccount.new(1000)
{:ok, after_withdraw} = BankAccount.withdraw(account, 300)
IO.puts("引き出し後: #{after_withdraw.balance}")
IO.puts("元の値: #{account.balance}")

case BankAccount.withdraw(after_withdraw, 5000) do
  {:ok, account} -> IO.puts("残高: #{account.balance}")
  {:error, :insufficient_funds} -> IO.puts("残高不足")
end

# 続けて引き出す。途中で失敗したら、その値がそのまま返る
result =
  with {:ok, first} <- BankAccount.withdraw(account, 600),
       {:ok, second} <- BankAccount.withdraw(first, 600) do
    {:ok, second}
  end

IO.inspect(result, label: "600円を2回")
```

### 実行する

```bash
java 03-modeling-and-errors/BankAccount.java
elixir 03-modeling-and-errors/bank_account.exs
```

<details><summary>結果</summary>

```
# Java
残高: 700
残高不足
# Elixir
引き出し後: 700
元の値: 1000
残高不足
600円を2回: {:error, :insufficient_funds}
```

</details>

<details><summary>解説</summary>

Javaの`withdraw`は、自分自身を書き換えます。Elixirの`withdraw`は、口座を受け取り、新しい口座を返します。`account.withdraw(300)`が`BankAccount.withdraw(account, 300)`になり、主役のデータが第1引数に移ったと考えると読みやすくなります。

残高不足は、起こることがわかっている失敗です。そこで例外ではなく、`{:error, 理由}`という値で返します。`with`は、成功している間だけ次へ進み、合わない値が来たらそれをそのまま返します。Javaで`try`の中に処理を並べる形に近いものです。

元の値が残るので、「失敗したら元に戻す」処理は要りません。

</details>

### 変えてみる

- `deposit`（預け入れ）を足し、0円以下なら`{:error, :invalid_amount}`を返す
- 口座から口座へ送金する関数を`with`で書き、失敗したときに両方の口座が変わらないことを確かめる

## 4. 共有する状態（9、10章）

### 予想する

Javaの`plain`は100万になるか。Elixirの「getとputに分割」は10万になるか。

### コード

Java（[SharedCounter.java](04-shared-counter/SharedCounter.java)）

```java
import java.util.concurrent.Executors;
import java.util.concurrent.atomic.AtomicInteger;

public class SharedCounter {
    static int plain = 0;
    static final AtomicInteger atomic = new AtomicInteger();

    public static void main(String[] args) {
        try (var executor = Executors.newVirtualThreadPerTaskExecutor()) {
            for (int i = 0; i < 1000; i++) {
                executor.submit(() -> {
                    for (int j = 0; j < 1000; j++) {
                        plain++; // 読み取り・加算・書き込みの間に割り込まれる
                        atomic.incrementAndGet();
                    }
                });
            }
        } // 全タスクの完了を待つ
        System.out.println("期待する値: 1000000");
        System.out.println("plain:  " + plain);
        System.out.println("atomic: " + atomic.get());
    }
}
```

Elixir（[shared_counter.exs](04-shared-counter/shared_counter.exs)）

```elixir
defmodule Counter do
  use GenServer

  def start_link, do: GenServer.start_link(__MODULE__, 0)
  def increment(pid), do: GenServer.call(pid, :increment)
  def get(pid), do: GenServer.call(pid, :get)
  def put(pid, value), do: GenServer.call(pid, {:put, value})

  @impl true
  def init(count), do: {:ok, count}

  @impl true
  def handle_call(:increment, _from, count),
    do: {:reply, :ok, count + 1}

  def handle_call(:get, _from, count), do: {:reply, count, count}
  def handle_call({:put, value}, _from, _count), do: {:reply, :ok, value}
end

run = fn work ->
  {:ok, pid} = Counter.start_link()

  1..1000
  |> Enum.map(fn _ ->
    Task.async(fn -> for _ <- 1..100, do: work.(pid) end)
  end)
  |> Task.await_many(60_000)

  Counter.get(pid)
end

IO.puts("期待する値: 100000")
IO.puts("incrementを依頼: #{run.(&Counter.increment/1)}")

# 読み取りと書き込みを別々に依頼すると、間に割り込まれる
racy = fn pid -> Counter.put(pid, Counter.get(pid) + 1) end
IO.puts("getとputに分割: #{run.(racy)}")
```

### 実行する

```bash
java 04-shared-counter/SharedCounter.java
elixir 04-shared-counter/shared_counter.exs
```

<details><summary>結果</summary>

```
# Java（plainは毎回変わる）
期待する値: 1000000
plain:  392494
atomic: 1000000
# Elixir（最後の値は毎回変わる）
期待する値: 100000
incrementを依頼: 100000
getとputに分割: 214
```

</details>

<details><summary>解説</summary>

Javaの`plain++`は、読み取り、加算、書き込みの3つに分かれ、間に割り込まれます。Elixirでは、カウンターの値を持つのは1つのプロセスだけです。依頼は届いた順に1つずつ処理されるので、ロックを書かなくても正しく数えられます。

しかし、最後の結果を見てください。読み取りと書き込みを別の依頼に分けると、Elixirでも更新が失われます。メッセージを使えば競合が消えるわけではありません。`synchronized`に入れる範囲を、1つのメッセージにまとめる必要があります。

</details>

### 変えてみる

- 「10未満のときだけ1を足す」操作を、更新が失われない形で加える
- `GenServer`の代わりに`Agent.update/2`で書き直す

## 5. 10万個を起動する（1、9章）

### 予想する

10万個の仮想スレッドと、10万個のプロセス。どちらが、どのくらい速いか。

### コード

Java（[ManyThreads.java](05-many-processes/ManyThreads.java)）

```java
import java.util.concurrent.LinkedBlockingQueue;

public class ManyThreads {
    public static void main(String[] args) throws InterruptedException {
        int count = 100_000;
        var mailbox = new LinkedBlockingQueue<Integer>();
        long start = System.nanoTime();
        for (int n = 1; n <= count; n++) {
            int value = n * 2;
            Thread.startVirtualThread(() -> mailbox.add(value));
        }
        long sum = 0;
        for (int i = 0; i < count; i++) sum += mailbox.take();
        long millis = (System.nanoTime() - start) / 1_000_000;
        System.out.println("合計: " + sum);
        System.out.println("時間: " + millis + "ミリ秒");
    }
}
```

Elixir（[many_processes.exs](05-many-processes/many_processes.exs)）

```elixir
count = 100_000
parent = self()

{time, sum} =
  :timer.tc(fn ->
    for n <- 1..count, do: spawn(fn -> send(parent, n * 2) end)

    Enum.reduce(1..count, 0, fn _, sum ->
      receive do
        value -> sum + value
      end
    end)
  end)

IO.puts("合計: #{sum}")
IO.puts("時間: #{div(time, 1000)}ミリ秒")

pid = spawn(fn -> Process.sleep(:infinity) end)
{:memory, bytes} = Process.info(pid, :memory)
IO.puts("起動直後のプロセス1個のメモリ: #{bytes}バイト")
```

### 実行する

```bash
java 05-many-processes/ManyThreads.java
elixir 05-many-processes/many_processes.exs
```

<details><summary>結果</summary>

```
# Java
合計: 10000100000
時間: 144〜198ミリ秒
# Elixir
合計: 10000100000
時間: 127〜131ミリ秒
起動直後のプロセス1個のメモリ: 2616バイト
```

</details>

<details><summary>解説</summary>

どちらも簡単に10万個を起動できます。この程度の差は、Javaの起動直後の遅さや計測の揺れでも変わるので、優劣の根拠にはなりません。

「Elixirは軽いスレッドを大量に作れる」という説明は、古いJavaと比べたときのものです。いまのJavaとの違いは、次の6と7にあります。

</details>

### 変えてみる

- Javaの`Thread.startVirtualThread`を`new Thread(...).start()`に変え、数を1,000から少しずつ増やして時間を測る（いきなり10万個にしない）
- 起動したプロセスの中で大きなリストを作り、`Process.info(pid, :memory)`の変化を見る

## 6. 計算を続ける処理がいるとき（1、9章）

### 予想する

CPUのコアと同じ数の処理が、2秒間計算を続けている。そこに一瞬で終わる仕事を足すと、どのくらい待つか。

### コード

Java（[FairScheduling.java](06-fair-scheduling/FairScheduling.java)）

```java
public class FairScheduling {
    static void busy(long millis) {
        long end = System.nanoTime() + millis * 1_000_000;
        while (System.nanoTime() < end) {} // I/Oを待たず計算し続ける
    }

    public static void main(String[] args) throws InterruptedException {
        int cores = Runtime.getRuntime().availableProcessors();
        for (int i = 0; i < cores; i++) {
            Thread.startVirtualThread(() -> busy(2000));
        }
        Thread.sleep(100);

        long start = System.nanoTime();
        Thread light = Thread.startVirtualThread(() -> {});
        light.join();
        long waited = (System.nanoTime() - start) / 1_000_000;
        System.out.println("軽い仕事が終わるまで: " + waited + "ミリ秒");
    }
}
```

Elixir（[fair_scheduling.exs](06-fair-scheduling/fair_scheduling.exs)）

```elixir
defmodule Busy do
  # I/Oを待たず計算し続ける
  def run(until) do
    if System.monotonic_time(:millisecond) < until, do: run(until)
  end
end

cores = System.schedulers_online()
until = System.monotonic_time(:millisecond) + 2000
for _ <- 1..cores, do: spawn(fn -> Busy.run(until) end)
Process.sleep(100)

{time, :done} =
  :timer.tc(fn -> Task.await(Task.async(fn -> :done end)) end)

IO.puts("軽い仕事が終わるまで: #{Float.round(time / 1000, 1)}ミリ秒")
```

### 実行する

```bash
java 06-fair-scheduling/FairScheduling.java
elixir 06-fair-scheduling/fair_scheduling.exs
```

<details><summary>結果</summary>

```
# Java
軽い仕事が終わるまで: 1896ミリ秒
# Elixir
軽い仕事が終わるまで: 2.0ミリ秒
```

</details>

<details><summary>解説</summary>

ここではっきり差が出ます。Javaの仮想スレッドは、I/Oなどで待つときに席を譲ります。計算を続ける処理は席を譲らないため、軽い仕事は計算が終わるまで待たされました。JEP 444にも、仮想スレッドのスケジューラーには時間分割がないと書かれています。

Erlang VMは、プロセスごとに仕事の量を数え、使い切ると次のプロセスに切り替えます。重い処理が混ざっても、ほかの応答が保たれます。

公平のために補うと、Javaでは、計算の多い仕事をOSのスレッド（プラットフォームスレッド）のプールに分ければこの問題を避けられます。また、Erlang VMは合計の計算を速くするわけではありません。切り替えが公平だという違いです。

</details>

### 変えてみる

- Javaの重い処理を`Thread.ofPlatform().start(...)`に変え、結果を比べる
- Elixirの重い処理の数を、コア数の10倍にして応答時間を測る

## 7. 途中で失敗したとき（7、11章）

### 予想する

送金の途中で例外が起きたとき、2つの口座の合計は1,000円のままか。その失敗には、誰が気付くか。

### コード

Java（[CrashAndState.java](07-crash-and-restart/CrashAndState.java)）

```java
import java.util.concurrent.Executors;

public class CrashAndState {
    static class Bank {
        int a = 1000;
        int b = 0;

        synchronized void transfer(int amount, boolean broken) {
            a -= amount;
            if (broken) throw new IllegalStateException("送金の途中で失敗");
            b += amount;
        }
    }

    public static void main(String[] args) {
        Bank bank = new Bank();
        try (var executor = Executors.newVirtualThreadPerTaskExecutor()) {
            // Futureを確認しないと、例外が起きたことにも気付けない
            executor.submit(() -> bank.transfer(300, true));
        }
        System.out.println("a=" + bank.a + ", b=" + bank.b
            + ", 合計=" + (bank.a + bank.b));
    }
}
```

Elixir（[crash_and_restart.exs](07-crash-and-restart/crash_and_restart.exs)）

```elixir
defmodule Bank do
  use GenServer

  def start_link(state),
    do: GenServer.start_link(__MODULE__, state, name: __MODULE__)

  def balances, do: GenServer.call(__MODULE__, :balances)

  def transfer(amount, broken?),
    do: GenServer.call(__MODULE__, {:transfer, amount, broken?})

  @impl true
  def init(state), do: {:ok, state}

  @impl true
  def handle_call(:balances, _from, state), do: {:reply, state, state}

  def handle_call({:transfer, amount, broken?}, _from, state) do
    state = %{state | a: state.a - amount}
    if broken?, do: raise("送金の途中で失敗")
    state = %{state | b: state.b + amount}
    {:reply, :ok, state}
  end
end

{:ok, _} =
  Supervisor.start_link([{Bank, %{a: 1000, b: 0}}],
    strategy: :one_for_one
  )

:ok = Bank.transfer(100, false)
IO.inspect(Bank.balances(), label: "成功した送金のあと")
old_pid = Process.whereis(Bank)

# サーバーが落ちると、返事を待っていた側にも終了が伝わる
try do
  Bank.transfer(300, true)
catch
  :exit, _reason -> IO.puts("呼び出し側: 失敗に気付いた")
end

Process.sleep(100)
IO.puts("別のプロセスになった: #{Process.whereis(Bank) != old_pid}")
IO.inspect(Bank.balances(), label: "再起動のあと")
```

### 実行する

```bash
java 07-crash-and-restart/CrashAndState.java
elixir 07-crash-and-restart/crash_and_restart.exs
```

<details><summary>結果</summary>

```
# Java
a=700, b=0, 合計=700
# Elixir（途中に、サーバーが落ちた記録が出る）
成功した送金のあと: %{b: 100, a: 900}
呼び出し側: 失敗に気付いた
別のプロセスになった: true
再起動のあと: %{b: 0, a: 1000}
```

</details>

<details><summary>解説</summary>

Javaでは、`synchronized`を付けていても、減らしただけの状態が残り、300円が消えました。しかも、`Future`を確かめていないので、失敗したことにも気付けません。

Elixirでは、処理が最後まで進まないと新しい状態が使われません。サーバーのプロセスは落ち、中途半端な状態も一緒に消えます。スーパーバイザーが、確実に正しい初期状態から新しいプロセスを起動しました。呼び出し側にも失敗が伝わっています。

再起動の代償も見えています。先に成功した100円の送金まで、なかったことになりました。再起動は、直前の状態に戻すことではありません。残すべきデータは、データベースなどに置く必要があります。

Javaでも、値を先に計算してから最後にまとめて書き換えれば、壊れた状態は防げます。Elixirでは、それが普通に書いたときの形になります。

</details>

### 変えてみる

- `Process.sleep(100)`の後に、もう一度落とす処理を足す。5秒の間に4回落とすと何が起こるかを調べる（ヒント: `max_restarts`）
- 残高が足りない送金を、落とすのではなく`{:error, :insufficient_funds}`で断るように変える

## 8. プロセスはオブジェクトではない（10、13章）

### 予想する

100ミリ秒かかる計算を、10か所から同時に頼む。GenServerに頼む場合と、関数を直接呼ぶ場合で、かかる時間はどう違うか。

### コード

Elixir（[process_is_not_object.exs](08-process-is-not-object/process_is_not_object.exs)）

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

### 実行する

```bash
elixir 08-process-is-not-object/process_is_not_object.exs
```

<details><summary>結果</summary>

```
GenServerに依頼: 1010ミリ秒
関数を直接呼ぶ: 102ミリ秒
```

</details>

<details><summary>解説</summary>

Javaの感覚では、計算を受け持つサービスクラスを作り、そのインスタンスに頼みたくなります。これをGenServerに置き換えると、依頼が1列に並び、同時に進められなくなります。Javaでいえば、すべてのメソッドに`synchronized`を付けたのと同じ状態です。

関数は、呼び出した側のプロセスで動きます。10個のプロセスから呼べば、10個同時に進みます。状態を持たない計算に、プロセスは必要ありません。

迷ったら、次の3つを確かめます。同時に動かしたいか。失敗を切り離したいか。共有する状態の順番を守りたいか。どれでもなければ、関数で十分です。

</details>

### 変えてみる

- 依頼の数を60に増やし、何が起こるかを見る（ヒント: 返事を待つ時間は、既定では5秒）
- 自分がJavaで書いたクラスを1つ選び、構造体、モジュール、プロセスのどれに分かれるかを考える

## 理解の確認

次の問いに自分の言葉で答えられれば、フェーズ2に進む準備ができています。答えにくかった番号は、本でも丁寧な説明が必要な箇所です。

1. `x = x + 1`と書けるのに、値が変わらないとはどういうことか
2. Javaのパターンマッチと比べ、Elixirのほうが弱い点は何か
3. `{:error, 理由}`で返す失敗と、落とす失敗は、どう見分けるか
4. ロックがないElixirでも、更新が失われるのはどんなときか
5. 仮想スレッドがあるJavaと比べ、Erlang VMは何が違うか
6. 再起動したプロセスは、どの状態から始まるか。それはなぜ役に立つか
7. クラスをGenServerに置き換えてはいけないのは、どんなときか
