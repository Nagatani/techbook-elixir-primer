# 動かして理解する：JavaからElixirへ

Javaがわかる人が、Elixirの考え方を自分の手で確かめるための教材です。17題あります。1〜8はJavaと比べながら考え方を切り替える題、9〜17はElixirだけでErlang VMの性質と言語の落とし穴を確かめる題です。Javaのコードは比べて理解するためのもので、書籍には載せません。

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

## 9. VMの中をのぞく（9、12章）

### 予想する

生きているプロセスは何個か。メモリの内訳で、いちばん大きいのは何か。

### コード

Elixir（[look_inside_vm.exs](09-look-inside-vm/look_inside_vm.exs)）

```elixir
mb = fn bytes -> Float.round(bytes / 1_048_576, 1) end

IO.puts("OSのプロセス番号: #{System.pid()}")
IO.puts("OTP: #{System.otp_release()}")
IO.puts("動いているスケジューラー: #{System.schedulers_online()}")
IO.puts("生きているプロセス: #{length(Process.list())}")
IO.puts("プロセスの上限: #{:erlang.system_info(:process_limit)}")
IO.puts("アトムの数: #{:erlang.system_info(:atom_count)}")
IO.puts("アトムの上限: #{:erlang.system_info(:atom_limit)}")

IO.puts("メモリの内訳（MB）")

for kind <- [:total, :processes, :binary, :ets, :atom, :code] do
  IO.puts("  #{kind}: #{mb.(:erlang.memory(kind))}")
end

# 1つのプロセスの中を見る
pid = spawn(fn -> Process.sleep(:infinity) end)
keys = [:memory, :heap_size, :message_queue_len, :links]
IO.inspect(Process.info(pid, keys), label: "起動直後のプロセス")
```

### 実行する

```bash
elixir 09-look-inside-vm/look_inside_vm.exs
```

<details><summary>結果</summary>

```
OSのプロセス番号: 1
OTP: 29
動いているスケジューラー: 8
生きているプロセス: 53
プロセスの上限: 1048576
アトムの数: 18248
アトムの上限: 1048576
メモリの内訳（MB）
  total: 53.1
  processes: 13.9
  binary: 0.1
  ets: 0.6
  atom: 0.5
  code: 10.2
起動直後のプロセス: [memory: 2624, heap_size: 233, message_queue_len: 0, links: []]
```

</details>

<details><summary>解説</summary>

何も作っていないのに、すでに数十個のプロセスが動いています。Elixir自身や標準ライブラリも、プロセスで作られているからです。

OSから見ると、これらは全部で1つのプロセスです。JVMと違い、メモリは「プロセスのヒープ」「バイナリ」「ETS」「アトム」などに分かれて表示されます。メモリが増えたときは、どれが増えたかを見れば、原因を絞れます。

`heap_size`の単位はバイトではなく、ワード（64ビット環境では8バイト）です。この結果はコンテナーの中で動かした例なので、OSのプロセス番号が1になっています。

</details>

### 変えてみる

- `iex`を起動し、`:observer.start()`で同じ情報を画面で見る（環境によっては動かない）
- プロセスを1万個作ってから、もう一度内訳を表示する

## 10. たまる手紙（10章）

### 予想する

1件に1ミリ秒かかる相手へ1000件送る。`cast`と`call`で、送る側の時間と、相手に残る手紙の数はどうなるか。

### コード

Elixir（[mailbox.exs](10-mailbox/mailbox.exs)）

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
  IO.puts("  たまった手紙 #{info[:message_queue_len]}")
  IO.puts("  メモリ #{div(info[:memory], 1024)}KB")
end

{:ok, a} = SlowLogger.start_link()
report.("cast", a, fn n -> SlowLogger.log_cast(a, "message #{n}") end)

{:ok, b} = SlowLogger.start_link()
report.("call", b, fn n -> SlowLogger.log_call(b, "message #{n}") end)
```

### 実行する

```bash
elixir 10-mailbox/mailbox.exs
```

<details><summary>結果</summary>

```
cast: 送る側の時間 0ミリ秒
  たまった手紙 999
  メモリ 165KB
call: 送る側の時間 2099ミリ秒
  たまった手紙 0
  メモリ 8KB
```

</details>

<details><summary>解説</summary>

`cast`は一瞬で終わりますが、仕事が終わったわけではありません。相手のメールボックスに積んだだけです。送る速さが処理の速さを上回り続けると、メモリを使い切るまで伸びます。

`call`は返事を待つので、送る側が相手の速さに合わせられます。Javaでいえば、上限のないキューと、空きを待つキューの違いに近いものです。

</details>

### 変えてみる

- `cast`を10万件に増やし、メモリの使用量を見る
- 送る側のプロセスを100個に増やし、`call`でも列ができることを確かめる

## 11. 小さな切れ端が、大きな値を残す（9、21章）

### 予想する

1MBのバイナリから64バイトまたは65バイトを切り出し、100個のプロセスで持ち続ける。使用量はどれだけ違うか。

### コード

Elixir（[binary_reference.exs](11-binary-reference/binary_reference.exs)）

```elixir
defmodule Holder do
  # 1MBのバイナリの一部だけを覚えるプロセスを100個作る
  def start_all(keep) do
    for _ <- 1..100 do
      spawn(fn ->
        big = :binary.copy("x", 1_000_000)
        small = keep.(big)
        # 使い終わった値を片付けてから待つ
        :erlang.garbage_collect()
        wait(small)
      end)
    end
  end

  defp wait(small) do
    receive do
      :show -> IO.puts(small)
    end
  end
end

measure = fn label, keep ->
  before = :erlang.memory(:binary)
  pids = Holder.start_all(keep)
  Process.sleep(500)
  used = :erlang.memory(:binary) - before
  IO.puts("#{label}: #{div(used, 1000)}KB")
  Enum.each(pids, &Process.exit(&1, :kill))
  Process.sleep(200)
end

measure.("64バイトを切り出す", fn big ->
  binary_part(big, 0, 64)
end)

measure.("65バイトを切り出す", fn big ->
  binary_part(big, 0, 65)
end)

measure.("65バイトをコピーする", fn big ->
  big |> binary_part(0, 65) |> :binary.copy()
end)
```

### 実行する

```bash
elixir 11-binary-reference/binary_reference.exs
```

<details><summary>結果</summary>

```
64バイトを切り出す: 0KB
65バイトを切り出す: 100005KB
65バイトをコピーする: 12KB
```

</details>

<details><summary>解説</summary>

64バイトまでのバイナリは、プロセスのヒープに置かれます。それより大きい切れ端は、元のバイナリへの参照になります。1バイトの違いで、1MBの全体が100個ぶん残りました。

`:binary.copy/1`を使うと、必要な部分だけの新しいバイナリになり、元の値を片付けられます。ファイルや通信で受け取った大きなデータの一部を、長く持つときに使います。短い時間で使い終わる値には必要ありません。

</details>

### 変えてみる

- `binary_part/3`の代わりに、`<<head::binary-size(65), _::binary>>`のパターンマッチで切り出す
- `:erlang.garbage_collect()`の行を消すと、結果がどう変わるかを見る

## 12. アトムを作りすぎるとVMが止まる（3、21章）

### 予想する

`--crash`を付けると、上限を超えるまでアトムを作る。`try`で囲んであるので、`rescue`で防げるか。

### コード

Elixir（[atom_limit.exs](12-atom-limit/atom_limit.exs)）

```elixir
count = fn -> :erlang.system_info(:atom_count) end

before = count.()
Enum.each(1..10_000, fn n -> String.to_atom("user_#{n}") end)
:erlang.garbage_collect()
IO.puts("増えたアトム: #{count.() - before}")

# すでにあるアトムにだけ変換する
try do
  String.to_existing_atom("this_atom_does_not_exist_yet")
rescue
  e in ArgumentError -> IO.puts("変換しない: #{inspect(e.__struct__)}")
end

if "--crash" in System.argv() do
  IO.puts("上限を超えるまでアトムを作ります")

  # try で囲んでも、VMの停止は防げない
  try do
    Enum.each(1..2_000_000, fn n -> String.to_atom("x_#{n}") end)
  rescue
    _ -> IO.puts("ここには来ない")
  end
end
```

### 実行する

```bash
elixir 12-atom-limit/atom_limit.exs --crash
```

`--crash`を付けると、VMを停止させます。止まるのは、このコマンドで起動したVMだけです。作業中のディレクトリに`erl_crash.dump`が残るので、終わったら消して構いません。

<details><summary>結果</summary>

```
増えたアトム: 10001
変換しない: ArgumentError
上限を超えるまでアトムを作ります
no more index entries in atom_tab (max=1048576)

Crash dump is being written to: erl_crash.dump...done
```

</details>

<details><summary>解説</summary>

`rescue`には届かず、VM全体が止まりました。ほかのプロセスも、スーパーバイザーも一緒に終わります。

利用者の入力からアトムを作る処理があると、外から止められてしまいます。Javaの文字列の`intern`とは違い、使わなくなったアトムも回収されません。

</details>

### 変えてみる

- `String.to_atom("user_#{n}")`を2回繰り返すと、増える数はどうなるか

## 13. 渡すつもりのない値までコピーされる（9、13章）

### 予想する

どちらの関数も、使うのは名前だけである。プロセスのメモリは同じになるか。

### コード

Elixir（[copy_between_processes.exs](13-copy-between-processes/copy_between_processes.exs)）

```elixir
size = fn pid ->
  Process.sleep(200)
  {:memory, bytes} = Process.info(pid, :memory)
  "#{div(bytes, 1024)}KB"
end

wait = fn value ->
  receive do
    :show -> IO.inspect(value)
  end
end

state = %{name: "QuickPoll", votes: Enum.to_list(1..100_000)}

# 無名関数が state を使うと、state 全体がコピーされる
whole = spawn(fn -> wait.(state.name) end)
IO.puts("state を渡す: #{size.(whole)}")

# 先に必要な値だけを取り出す
name = state.name
part = spawn(fn -> wait.(name) end)
IO.puts("name だけを渡す: #{size.(part)}")
```

### 実行する

```bash
elixir 13-copy-between-processes/copy_between_processes.exs
```

<details><summary>結果</summary>

```
state を渡す: 2486KB
name だけを渡す: 2KB
```

</details>

<details><summary>解説</summary>

無名関数は、使っている変数`state`を丸ごと覚えます。`spawn`は、その関数を新しいプロセスにコピーします。`state.name`と書いても、覚えるのは`state`全体です。

Javaのラムダ式は参照を持つだけなので、この負担はありません。Elixirでは、プロセスの境目を越える前に、必要な値だけを取り出します。GenServerの中から`Task`を起動するときに、特に起こりやすい問題です。

</details>

### 変えてみる

- `votes`を、同じ長さの文字列`String.duplicate("x", 100_000)`に変えて比べる（ヒント: 大きなバイナリの扱い）

## 14. 失敗と時間切れの伝わり方（10、13章）

### 予想する

`try`は`Task`の中の失敗を捕まえられるか。100ミリ秒で時間切れになった仕事は、終わるか、取り消されるか。

### コード

Elixir（[failure_propagation.exs](14-failure-propagation/failure_propagation.exs)）

```elixir
Logger.configure(level: :none)

# 別のプロセスで動かし、最後まで進めたかを確かめる
run = fn label, work ->
  {pid, ref} = spawn_monitor(work)

  receive do
    {:DOWN, ^ref, :process, ^pid, :normal} ->
      IO.puts("#{label}: 最後まで動いた")

    {:DOWN, ^ref, :process, ^pid, _reason} ->
      IO.puts("#{label}: 途中で落ちた")
  end
end

run.("try で囲んだ Task.async", fn ->
  try do
    Task.await(Task.async(fn -> raise "失敗" end))
  rescue
    _ -> IO.puts("ここには来ない")
  end
end)

run.("Task.Supervisor.async_nolink", fn ->
  {:ok, sup} = Task.Supervisor.start_link()
  task = Task.Supervisor.async_nolink(sup, fn -> raise "失敗" end)

  case Task.yield(task, 1000) do
    {:ok, value} -> IO.inspect(value)
    {:exit, _reason} -> IO.puts("失敗を値として受け取った")
    nil -> Task.shutdown(task)
  end
end)

defmodule Slow do
  use GenServer

  @impl true
  def init(_), do: {:ok, 0}

  @impl true
  def handle_call(:work, _from, count) do
    Process.sleep(300)
    {:reply, :ok, count + 1}
  end

  def handle_call(:count, _from, count), do: {:reply, count, count}
end

{:ok, pid} = GenServer.start_link(Slow, nil)

try do
  GenServer.call(pid, :work, 100)
catch
  :exit, {:timeout, _} -> IO.puts("時間切れ")
end

# 時間切れになっても、頼んだ仕事は取り消されない
IO.puts("終わった仕事: #{GenServer.call(pid, :count)}")
```

### 実行する

```bash
elixir 14-failure-propagation/failure_propagation.exs
```

<details><summary>結果</summary>

```
try で囲んだ Task.async: 途中で落ちた
失敗を値として受け取った
Task.Supervisor.async_nolink: 最後まで動いた
時間切れ
終わった仕事: 1
```

</details>

<details><summary>解説</summary>

`Task.async`は、呼び出した側とリンクします。タスクが落ちると、`rescue`に関係なく、呼び出した側も落ちます。片方だけが残って中途半端な状態になるのを防ぐための設計です。失敗しても続けたいときは、`Task.Supervisor.async_nolink`を使います。Javaの`Future.get()`が投げる`ExecutionException`とは、考え方が違います。

`GenServer.call`の時間切れは「返事を待つのをやめた」だけです。仕事は最後まで行われ、「終わった仕事」は1になりました。時間切れのあとにやり直すと、投票が2回数えられるかもしれません。

</details>

### 変えてみる

- 時間切れのあとにもう一度`:work`を頼み、仕事が2回行われることを確かめる
- `Task.await`の代わりに`Task.yield`を使うと、呼び出した側は助かるかを試す

## 15. 言語の落とし穴（3、6章）

### 予想する

右側の値を隠して、1行ずつ予想する。

### コード

Elixir（[language_gotchas.exs](15-language-gotchas/language_gotchas.exs)）

```elixir
show = fn label, value -> IO.puts("#{label} => #{inspect(value)}") end

# 数と比較
show.("10 / 2", 10 / 2)
show.("div(10, 3)", div(10, 3))
show.("1 == 1.0", 1 == 1.0)
show.("1 === 1.0", 1 === 1.0)
show.("nil > 100", Enum.max([nil, 100]))

# 偽になるのは false と nil だけ
show.("0 は真か", if(0, do: "真", else: "偽"))
show.("空文字列は真か", if("", do: "真", else: "偽"))

# 日付の比較
early = ~D[2026-02-01]
late = ~D[2026-01-31]
show.("構造としての比較", Enum.max([early, late]))
show.("日付としての比較", Enum.max([early, late], Date))

# 文字列と文字リスト
show.("[72, 105]", [72, 105])
show.("同じ値か", [72, 105] == ~c"Hi")
show.("byte_size", byte_size("投票"))
show.("String.length", String.length("投票"))

# マップの空パターンは、どのマップにも合う
result =
  case %{id: 1} do
    %{} -> "合う"
  end

show.("%{} と %{id: 1}", result)

# 無いキーの読み方で、失敗のしかたが変わる
poll = %{title: "昼食"}
show.("poll[:titel]", poll[:titel])

try do
  Map.fetch!(poll, :titel)
rescue
  e in KeyError -> show.("Map.fetch!", e.__struct__)
end

# if の中の束縛は外に出ない
status = "受付中"

if true do
  status = "終了"
  show.("if の中", status)
end

show.("if の外", status)
```

### 実行する

```bash
elixir 15-language-gotchas/language_gotchas.exs
```

<details><summary>結果</summary>

```
10 / 2 => 5.0
div(10, 3) => 3
1 == 1.0 => true
1 === 1.0 => false
nil > 100 => nil
0 は真か => "真"
空文字列は真か => "真"
構造としての比較 => ~D[2026-01-31]
日付としての比較 => ~D[2026-02-01]
[72, 105] => ~c"Hi"
同じ値か => true
byte_size => 6
String.length => 2
%{} と %{id: 1} => "合う"
poll[:titel] => nil
Map.fetch! => KeyError
if の中 => "終了"
if の外 => "受付中"
```

</details>

<details><summary>解説</summary>

- `nil`は、どの数よりも大きいと判定される。違う型どうしの比較にも順番が決まっていて、エラーにならない
- 日付を普通に比べると、構造体の中身の順（ここでは`day`）で決まる。`Date`を渡すと、日付として比べる
- `[72, 105]`は、表示のされ方が違うだけで、整数のリストのまま
- `poll[:titel]`は打ち間違いに気づけない。必ずあるキーは`poll.title`や`Map.fetch!/2`で読む
- `if`の中の束縛は、外に出ない。`status = if ... do ... end`のように、結果を受け取る

</details>

### 変えてみる

- `if`の結果を`status`に束縛し、外でも「終了」になるように直す
- `Enum.sort`で日付を並べ、`Enum.sort(dates, Date)`と比べる

## 16. 共有メモリがなくても起こる不具合（9、10章）

### 予想する

GenServerどうしが互いに`call`すると、どうなるか。在庫が1個の商品を2人が同時に買うと、残りはいくつになるか。

### コード

Elixir（[message_bugs.exs](16-message-bugs/message_bugs.exs)）

```elixir
Logger.configure(level: :none)

# 1. 互いに返事を待ち合う
defmodule Friend do
  use GenServer
  @impl true
  def init(_), do: {:ok, nil}

  @impl true
  def handle_call({:ask, other}, _from, state) do
    # 相手も自分の返事を待っているので、進まない
    {:reply, GenServer.call(other, :hello, 200), state}
  end

  def handle_call(:hello, _from, state), do: {:reply, :hi, state}
end

{:ok, a} = GenServer.start(Friend, nil)
{:ok, b} = GenServer.start(Friend, nil)

ask = fn from, to ->
  Task.async(fn ->
    try do
      GenServer.call(from, {:ask, to})
    catch
      :exit, _ -> :failed
    end
  end)
end

results = Task.await_many([ask.(a, b), ask.(b, a)])
IO.inspect(results, label: "互いに待つ")

# 2. 自分自身に call する
defmodule Myself do
  use GenServer
  @impl true
  def init(_), do: {:ok, nil}
  @impl true
  def handle_call(:run, _from, state) do
    {:reply, GenServer.call(self(), :other), state}
  end
end

{:ok, me} = GenServer.start(Myself, nil)

try do
  GenServer.call(me, :run)
catch
  :exit, {{reason, _}, _} -> IO.inspect(reason, label: "自分を呼ぶ")
end

# 3. 2通に分けた依頼の間に、ほかの依頼が割り込む
{:ok, stock} = Agent.start_link(fn -> 1 end)

buy_in_two_steps = fn ->
  left = Agent.get(stock, & &1)
  Process.sleep(10)

  if left > 0 do
    Agent.update(stock, &(&1 - 1))
    :bought
  else
    :sold_out
  end
end

results =
  [buy_in_two_steps, buy_in_two_steps]
  |> Enum.map(&Task.async/1)
  |> Task.await_many()

IO.inspect(results, label: "1個を2人が購入")
IO.inspect(Agent.get(stock, & &1), label: "残り")

# 4. 確認と更新を1通にまとめる
{:ok, stock} = Agent.start_link(fn -> 1 end)

buy = fn ->
  Agent.get_and_update(stock, fn
    left when left > 0 -> {:bought, left - 1}
    left -> {:sold_out, left}
  end)
end

results = [buy, buy] |> Enum.map(&Task.async/1) |> Task.await_many()
IO.inspect(Enum.sort(results), label: "まとめた場合")
```

### 実行する

```bash
elixir 16-message-bugs/message_bugs.exs
```

<details><summary>結果</summary>

```
互いに待つ: [:failed, :failed]
自分を呼ぶ: :calling_self
1個を2人が購入: [:bought, :bought]
残り: -1
まとめた場合: [:bought, :sold_out]
```

</details>

<details><summary>解説</summary>

- **互いに待つ:** 2つのGenServerは、どちらも相手の返事を待っていて、届いた依頼を処理できない。ロックを使っていなくても、デッドロックになる。`call`の時間切れがあるので、永久には止まらない。依頼の向きを一方向にそろえると防げる
- **自分を呼ぶ:** OTPが気づき、`:calling_self`で終わらせる。同じ処理を呼びたいときは、普通の関数に分けて直接呼ぶ
- **割り込み:** 確認と更新の間に、もう1人の確認が入った。在庫は-1になる。データ競合はないが、競合状態は起こる
- **まとめた場合:** 確認と更新を1通の手紙にすると、間に割り込まれない

分類は[learning-research.md](../learning-research.md)にまとめています。

</details>

### 変えてみる

- [See](../tools/README.md)を使い、割り込みが起きたときのメッセージの順番を表示する
- 「互いに待つ」を、片方を`cast`に変えて解決する

## 17. 再起動の上限は、共有される（11、12章）

### 予想する

10個の部屋のうち、部屋1だけが4回続けて落ちる。ほかの9部屋は、無事だろうか。

### コード

Elixir（[restart_limit.exs](17-restart-limit/restart_limit.exs)）

```elixir
Logger.configure(level: :none)

defmodule Room do
  use Agent

  def start_link(id) do
    Agent.start_link(fn -> 0 end, name: name(id))
  end

  def name(id), do: {:via, Registry, {Rooms, id}}

  # 部屋を落とし、立て直されるのを待つ
  def crash(id) do
    with [{pid, _}] <- Registry.lookup(Rooms, id) do
      Process.exit(pid, :kill)
      Process.sleep(20)
    end
  end
end

defmodule Check do
  # 部屋1だけを4回落とし、ほかの9部屋が無事かを数える
  def run(label, child_spec) do
    {:ok, sup} = DynamicSupervisor.start_link(max_restarts: 3)
    Process.unlink(sup)

    for id <- 1..10 do
      {:ok, _} = DynamicSupervisor.start_child(sup, child_spec.(id))
    end

    for _ <- 1..4, do: Room.crash(1)

    alive = Enum.count(2..10, &(Registry.lookup(Rooms, &1) != []))
    IO.puts("#{label}: ほかの9部屋のうち、無事なのは#{alive}部屋")
    if Process.alive?(sup), do: DynamicSupervisor.stop(sup)
  end
end

{:ok, _} = Registry.start_link(keys: :unique, name: Rooms)

# すべての部屋を、1つのスーパーバイザーが直接見る
Check.run("直接の子にする", fn id -> {Room, id} end)

# 部屋ごとに、専用のスーパーバイザーを挟む
Check.run("専用の監視役を挟む", fn id ->
  %{
    id: id,
    type: :supervisor,
    restart: :temporary,
    start:
      {Supervisor, :start_link, [[{Room, id}], [strategy: :one_for_one]]}
  }
end)
```

### 実行する

```bash
elixir 17-restart-limit/restart_limit.exs
```

<details><summary>結果</summary>

```
直接の子にする: ほかの9部屋のうち、無事なのは0部屋
専用の監視役を挟む: ほかの9部屋のうち、無事なのは9部屋
```

</details>

<details><summary>解説</summary>

スーパーバイザーには、再起動の回数の上限があります。既定では、5秒間に3回です。この回数は子ごとではなく、**1つのスーパーバイザーの下で合計して**数えます。上限を超えると、「自分では直せない」と判断して、残りの子も止めて終わります。

1つ目の形では、部屋1の失敗だけで上限を超え、無関係な9部屋も消えました。2つ目の形では、部屋ごとに専用のスーパーバイザーを挟みました。上限を超えて終わるのは、部屋1の監視役だけです。

「1つが落ちても、ほかは無事」という性質は、プロセスを分けるだけでは手に入りません。失敗がどこで止まるかは、監視ツリーの形で決まります。

</details>

### 変えてみる

- 専用のスーパーバイザーを`restart: :permanent`にすると、何が起こるか
- `max_restarts: 100`にするだけの直し方と比べる。どんなときに足りなくなるか

## 理解の確認

次の問いに自分の言葉で答えられれば、フェーズ2に進む準備ができています。答えにくかった番号は、本でも丁寧な説明が必要な箇所です。

1. `x = x + 1`と書けるのに、値が変わらないとはどういうことか
2. Javaのパターンマッチと比べ、Elixirのほうが弱い点は何か
3. `{:error, 理由}`で返す失敗と、落とす失敗は、どう見分けるか
4. ロックがないElixirでも、更新が失われるのはどんなときか
5. 仮想スレッドがあるJavaと比べ、Erlang VMは何が違うか
6. 再起動したプロセスは、どの状態から始まるか。それはなぜ役に立つか
7. クラスをGenServerに置き換えてはいけないのは、どんなときか
8. `cast`だけで作ったシステムに負荷が集中すると、何が起こるか
9. 監視ツリーがあっても防げない停止には、どんなものがあるか
10. `call`が時間切れになったあと、同じ依頼を送り直してよいのはどんなときか
