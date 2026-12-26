defmodule Drill.Functions do
  use Drill, title: "関数とパイプライン", chapter: 4

  drill "無名関数を呼ぶ", "変数に入った関数は、点を付けて呼ぶ。" do
    double = fn n -> n * 2 end
    assert double.(4) == __(8)
  end

  drill "& の省略記法", "&1、&2 は、1番目と2番目の引数を表す。" do
    add = &(&1 + &2)
    assert add.(2, 3) == __(5)
    assert Enum.map([1, 2], &(&1 * 10)) == __([10, 20])
  end

  drill "名前のある関数を渡す", "&モジュール.関数/引数の数 で、関数を値にする。" do
    assert Enum.map(["a", "b"], &String.upcase/1) == __(["A", "B"])
    assert is_function(&String.upcase/1, 1) == __(true)
  end

  drill "& の書き換え", "同じ意味の関数を、&1 を使って書く。" do
    long = fn text -> String.length(text) > 3 end
    short = __(&(String.length(&1) > 3))
    assert Enum.map(["abc", "abcd"], short) == [false, true]
    assert Enum.map(["abc", "abcd"], long) == [false, true]
  end

  drill "最後の式が戻り値", "return はない。最後に評価した式の値が返る。" do
    f = fn n ->
      _unused = n * 100
      n + 1
    end

    assert f.(1) == __(2)
  end

  defmodule Area do
    def of({:square, side}), do: side * side
    def of({:rect, w, h}), do: w * h
    def of(_), do: :unknown
  end

  drill "関数の節", "引数の形に合う、最初の節が選ばれる。" do
    assert Area.of({:square, 3}) == __(9)
    assert Area.of({:rect, 2, 5}) == __(10)
    assert Area.of({:circle, 1}) == __(:unknown)
  end

  defmodule Closed do
    def label(:open), do: "受付中"
    def label(:closed), do: "終了"
  end

  drill "合う節がない", "どの節にも合わない引数では FunctionClauseError になる。" do
    status = Enum.random([:paused])

    assert_raise __(FunctionClauseError), fn ->
      Closed.label(status)
    end
  end

  defmodule Greet do
    def hello(name, mark \\ "！"), do: "こんにちは、#{name}#{mark}"
  end

  drill "既定の引数", "\\\\ で既定値を付けると、引数の数が違う関数も作られる。" do
    assert Greet.hello("花子") == __("こんにちは、花子！")
    assert Greet.hello("花子", "。") == __("こんにちは、花子。")
    assert function_exported?(Greet, :hello, 1) == __(true)
  end

  defmodule Arity do
    def f(_), do: "1つ"
    def f(_, _), do: "2つ"
  end

  drill "引数の数が違えば別の関数", "f/1 と f/2 は、名前が同じだけの別の関数である。" do
    assert Arity.f(:a) == __("1つ")
    assert Arity.f(:a, :b) == __("2つ")
  end

  drill "パイプ", "左の値を、右の関数の第1引数に渡す。" do
    result = " Elixir " |> String.trim() |> String.downcase()
    assert result == __("elixir")
  end

  drill "パイプを普通の呼び出しに戻す", "a |> f(b) は f(a, b) と同じである。" do
    piped = "a-b-c" |> String.split("-") |> Enum.count()
    assert piped == __(Enum.count(String.split("a-b-c", "-")))
  end

  drill "パイプの先の余分な引数", "渡される値は第1引数。書いた引数は2番目からになる。" do
    assert 10 |> div(3) == __(3)
    assert 3 |> div(10) == __(0)
  end

  drill "then", "第1引数以外に渡したいときや、式を挟みたいときに使う。" do
    assert 5 |> then(&(100 - &1)) == __(95)
  end

  drill "tap", "関数を呼ぶが、元の値をそのまま次へ渡す。ログなどに使う。" do
    result = 5 |> tap(fn n -> n * 100 end) |> Kernel.+(1)
    assert result == __(6)
  end

  drill "関数を返す関数", "返された関数は、作られたときの値を覚えている。" do
    adder = fn n -> fn m -> n + m end end
    add5 = adder.(5)
    assert add5.(1) == __(6)
    assert adder.(10).(1) == __(11)
  end

  drill "関数を受け取る関数", "処理の一部を、呼ぶ側に任せられる。" do
    twice = fn f, value -> value |> f.() |> f.() end
    assert twice.(&(&1 * 3), 2) == __(18)
  end

  defmodule Rate do
    @tax 10
    def tax, do: @tax
    @tax 8
    def reduced, do: @tax
  end

  drill "モジュール属性", "コンパイル時に、その場所での値が埋め込まれる。" do
    assert Rate.tax() == __(10)
    assert Rate.reduced() == __(8)
  end

  defmodule Secret do
    def open, do: hidden()
    defp hidden, do: "中だけで使う"
  end

  drill "非公開の関数", "defp の関数は、同じモジュールの中からだけ呼べる。" do
    assert Secret.open() == __("中だけで使う")
    assert function_exported?(Secret, :hidden, 0) == __(false)
  end

  drill "名前から呼び出す", "apply は、モジュール、関数名、引数のリストを受け取る。" do
    assert apply(String, :upcase, ["a"]) == __("A")
    assert apply(Kernel, :max, [3, 9]) == __(9)
  end

  defmodule Fizz do
    def say(n) when rem(n, 15) == 0, do: "FizzBuzz"
    def say(n) when rem(n, 3) == 0, do: "Fizz"
    def say(n) when rem(n, 5) == 0, do: "Buzz"
    def say(n), do: n
  end

  drill "節の順番", "条件が狭い節を先に書く。15を最後にすると届かなくなる。" do
    assert Enum.map([1, 3, 5, 15], &Fizz.say/1) ==
             __([1, "Fizz", "Buzz", "FizzBuzz"])
  end

  drill "自分で書く", "名前の前後の空白を除き、「さん」を付ける。" do
    polite = fn name -> __(String.trim(name) <> "さん") end
    assert polite.(" 花子 ") == "花子さん"
    assert polite.("太郎") == "太郎さん"
  end
end
