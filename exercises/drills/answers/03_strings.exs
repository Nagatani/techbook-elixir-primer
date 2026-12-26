defmodule Drill.Strings do
  use Drill, title: "文字列とバイナリ", chapter: 3

  drill "つなげる", "<> でつなげる。値の埋め込みには \#{} を使う。" do
    name = "カレー"
    assert name <> "ライス" == __("カレーライス")
    assert "#{name}は#{1 + 2}票" == __("カレーは3票")
  end

  drill "文字数とバイト数", "文字列はUTF-8のバイナリ。日本語の多くは1文字3バイト。" do
    assert String.length("投票") == __(2)
    assert byte_size("投票") == __(6)
    assert byte_size("vote") == __(4)
  end

  drill "見た目の1文字", "String.length は書記素（見た目の1文字）を数える。" do
    # か と、結合用の濁点
    ga = "か\u3099"
    assert String.length(ga) == __(1)
    assert length(String.codepoints(ga)) == __(2)
  end

  drill "正規化", "見た目が同じでも、並びが違えば等しくない。" do
    a = "が"
    b = "か\u3099"
    assert a == b == __(false)
    assert String.equivalent?(a, b) == __(true)
  end

  drill "分ける、つなぐ", "split はリストを返し、Enum.join で戻せる。" do
    assert String.split("a,b,c", ",") == __(["a", "b", "c"])
    assert Enum.join(["a", "b"], "-") == __("a-b")
  end

  drill "空白で分ける", "区切りを省くと、連続する空白をまとめて扱う。" do
    assert String.split("  a   b ") == __(["a", "b"])
    assert String.split(" a", " ") == __(["", "a"])
  end

  drill "前後の空白", "trim は前後だけを削る。途中の空白は残る。" do
    assert String.trim("  昼 食  ") == __("昼 食")
  end

  drill "一部を取り出す", "slice の範囲には、末尾からの位置を負の数で書ける。" do
    assert String.slice("elixir", 0, 3) == __("eli")
    assert String.slice("elixir", -2..-1) == __("ir")
    assert String.at("elixir", 10) == __(nil)
  end

  drill "元の文字列は変わらない", "どの関数も、新しい文字列を返す。" do
    title = "lunch"
    upper = String.upcase(title)
    assert upper == __("LUNCH")
    assert title == __("lunch")
  end

  drill "数への変換", "parse は残りも返す。入力の検証には、残りが空かを見る。" do
    assert Integer.parse("42") == __({42, ""})
    assert Integer.parse("42票") == __({42, "票"})
    assert Integer.parse("票") == __(:error)
  end

  drill "失敗したら例外にする変換", "数だけだとわかっている文字列に使う。" do
    assert String.to_integer("42") == __(42)
    text = Enum.random(["42票"])

    assert_raise __(ArgumentError), fn ->
      String.to_integer(text)
    end
  end

  drill "文字リスト", "文字のコードのリスト。Erlangの関数で使うことがある。" do
    assert ~c"Hi" == __([72, 105])
    assert is_list(~c"Hi") == __(true)
    assert to_string(~c"Hi") == __("Hi")
  end

  drill "表示のされ方", "表示できるコードだけのリストは、文字リストとして表示される。" do
    assert inspect([72, 105]) == __(~s(~c"Hi"))
    assert inspect([1, 2]) == __("[1, 2]")
  end

  drill "文字のコード", "? を付けると、その文字のコードポイントになる。" do
    assert ?A == __(65)
    assert <<?A, ?B>> == __("AB")
  end

  drill "バイナリの中身", "<<>> は、バイトを並べて書く記法である。" do
    assert <<1, 2, 3>> == <<1>> <> __(<<2, 3>>)
    assert byte_size(<<0::16>>) == __(2)
  end

  drill "決まった形で読む", "長さを指定して、バイナリを分解できる。" do
    packet = <<1, 0, 5, "hello", "rest">>
    <<version, size::16, body::binary-size(size), rest::binary>> = packet
    assert version == __(1)
    assert size == __(5)
    assert body == __("hello")
    assert rest == __("rest")
  end

  drill "シジル", "区切りを選べるので、引用符をそのまま書ける。" do
    assert ~w(a b c) == __(["a", "b", "c"])
    assert ~w(open closed)a == __([:open, :closed])
    assert ~s(「"引用"」) == __("「\"引用\"」")
  end

  drill "ヒアドキュメント", "末尾に改行が付く。字下げは、閉じる記号の位置が基準になる。" do
    text = """
    1行目
      2行目
    """

    assert text == __("1行目\n  2行目\n")
  end

  drill "正規表現", "~r で書く。名前を付けると、マップで受け取れる。" do
    assert "2026-12" =~ ~r/^\d+-\d+$/
    pattern = ~r/(?<year>\d+)-(?<month>\d+)/
    found = Regex.named_captures(pattern, "2026-12")
    assert found["month"] == __("12")
  end

  drill "桁をそろえる", "pad_leading は足りない分を左に足す。" do
    assert String.pad_leading("7", 3, "0") == __("007")
    assert String.pad_leading("1234", 3, "0") == __("1234")
  end

  drill "IOデータ", "文字列を入れ子のリストのまま扱うと、つなげるコピーを減らせる。" do
    parts = ["昼食", [": ", ["3", "票"]]]
    assert IO.iodata_to_binary(parts) == __("昼食: 3票")
  end
end
