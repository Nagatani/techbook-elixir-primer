defmodule Drill.Protocols do
  use Drill, title: "ビヘイビアとプロトコル", chapter: 8

  defprotocol Describe do
    @fallback_to_any true
    def text(value)
  end

  defmodule Poll do
    defstruct [:title]
  end

  defimpl Describe, for: Poll do
    def text(poll), do: "投票「#{poll.title}」"
  end

  defimpl Describe, for: Integer do
    def text(n), do: "整数 #{n}"
  end

  defimpl Describe, for: Any do
    def text(_), do: "説明なし"
  end

  drill "型で処理が選ばれる", "プロトコルは、第1引数の型ごとに実装を持てる。" do
    assert Describe.text(%Poll{title: "昼食"}) == __("投票「昼食」")
    assert Describe.text(3) == __("整数 3")
  end

  drill "既定の実装",
        "@fallback_to_any を付けると、実装がない型は Any の実装を使う。" do
    assert Describe.text(:atom) == __("説明なし")
  end

  defmodule Point do
    defstruct [:x, :y]

    defimpl String.Chars do
      def to_string(p), do: "(#{p.x}, #{p.y})"
    end
  end

  drill "文字列への埋め込み", "埋め込みは String.Chars プロトコルを使う。" do
    assert "位置は#{%Point{x: 1, y: 2}}" == __("位置は(1, 2)")
  end

  drill "実装がない型", "埋め込めない型では Protocol.UndefinedError になる。" do
    value = Enum.random([%{a: 1}])

    assert_raise __(Protocol.UndefinedError), fn ->
      to_string(value)
    end
  end

  drill "Enum が何にでも使える理由",
        "リスト、マップ、範囲などが、Enumerable を実装している。" do
    assert Enum.count(%{a: 1, b: 2}) == __(2)
    assert Enum.count(1..10) == __(10)
    assert Enumerable.impl_for("文字列") == __(nil)
  end

  drill "Collectable", "Enum.into は、集める先の型に合わせて入れる。" do
    assert Enum.into([a: 1], %{b: 2}) == __(%{a: 1, b: 2})
    assert Enum.into(["a", "b"], "") == __("ab")
  end

  defmodule Notifier do
    @callback deliver(String.t()) :: {:ok, term} | {:error, term}
  end

  defmodule ConsoleNotifier do
    @behaviour Drill.Protocols.Notifier
    @impl true
    def deliver(text), do: {:ok, "画面: #{text}"}
  end

  defmodule SilentNotifier do
    @behaviour Drill.Protocols.Notifier
    @impl true
    def deliver(_text), do: {:ok, :skipped}
  end

  defmodule Announcer do
    def close(title, notifier), do: notifier.deliver("#{title}は終了")
  end

  drill "モジュールを差し替える",
        "モジュール名は値なので、変数に入れて呼び出せる。" do
    assert Announcer.close("昼食", ConsoleNotifier) ==
             __({:ok, "画面: 昼食は終了"})

    assert Announcer.close("昼食", SilentNotifier) == __({:ok, :skipped})
  end

  drill "約束の一覧", "ビヘイビアは、必要な関数の名前と引数の数を決める。" do
    assert Notifier.behaviour_info(:callbacks) == __(deliver: 1)
  end

  defmodule Countable do
    defmacro __using__(opts) do
      step = Keyword.get(opts, :step, 1)

      quote do
        def next(n), do: n + unquote(step)
        defoverridable next: 1
      end
    end
  end

  defmodule ByOne do
    use Countable
  end

  defmodule ByTen do
    use Countable, step: 10
  end

  defmodule Special do
    use Countable
    def next(n), do: super(n) * 100
  end

  drill "use は継承ではない",
        "use は、相手の __using__ が返すコードを、その場に書き加える。" do
    assert ByOne.next(1) == __(2)
    assert ByTen.next(1) == __(11)
    assert Special.next(1) == __(200)
  end

  drill "使い分け",
        "データの型で選ぶならプロトコル、モジュールで選ぶならビヘイビア。" do
    choose = fn
      "いろいろな型を同じ関数で表示したい" -> __(:protocol)
      "通知の送り先を、本番とテストで変えたい" -> __(:behaviour)
    end

    assert choose.("いろいろな型を同じ関数で表示したい") == :protocol
    assert choose.("通知の送り先を、本番とテストで変えたい") == :behaviour
  end
end
