defmodule Drill.Values do
  use Drill, title: "値と演算", chapter: 3

  drill "割り算の結果", "/ は、整数どうしでも必ず浮動小数点数を返す。" do
    assert 10 / 2 === __(5.0)
  end

  drill "整数の割り算と余り", "div/2 と rem/2 は関数。% という演算子はない。" do
    assert div(17, 5) == __(3)
    assert rem(17, 5) == __(2)
  end

  drill "負の数の余り",
        "rem は割られる数の符号に、Integer.mod は割る数の符号に従う。" do
    assert rem(-7, 3) == __(-1)
    assert Integer.mod(-7, 3) == __(2)
  end

  drill "大きな整数", "整数に桁あふれはない。必要なだけ桁が増える。" do
    assert Integer.pow(2, 64) == __(18_446_744_073_709_551_616)
  end

  drill "2種類の等しさ",
        "== は数の大きさだけを比べ、=== は整数か小数かも区別する。" do
    assert 1 == 1.0 == __(true)
    assert 1 === 1.0 == __(false)
  end

  drill "アトム", "名前そのものが値になる。true、false、nilもアトムである。" do
    assert is_atom(:ok) == __(true)
    assert is_atom(true) == __(true)
    assert nil == nil == __(true)
  end

  drill "モジュール名の正体",
        "大文字で始まる名前は、Elixir. が付いたアトムである。" do
    assert is_atom(String) == __(true)
    assert Atom.to_string(String) == __("Elixir.String")
  end

  drill "偽になる値", "偽として扱われるのは false と nil だけである。" do
    truthy? = fn value -> if value, do: true, else: false end
    assert truthy?.(0) == __(true)
    assert truthy?.("") == __(true)
    assert truthy?.([]) == __(true)
    assert truthy?.(nil) == __(false)
  end

  drill "|| は値を返す", "左が真なら左を、偽なら右を返す。既定値によく使う。" do
    assert (nil || "既定値") == __("既定値")
    assert (0 || "既定値") == __(0)
  end

  drill "&& も値を返す", "左が偽なら左を、真なら右を返す。" do
    assert (nil && "右") == __(nil)
    assert ("左" && "右") == __("右")
  end

  drill "|| と false",
        "false も偽なので既定値になる。false を残すなら Keyword.get などを使う。" do
    settings = [notify: false]
    assert (settings[:notify] || true) == __(true)
    assert Keyword.get(settings, :notify, true) == __(false)
  end

  drill "and は真偽値だけ", "左に真偽値でない値を渡すと BadBooleanError になる。" do
    left = Enum.random([1])

    assert_raise __(BadBooleanError), fn ->
      left and true
    end
  end

  drill "違う型の比較",
        "数 < アトム < … < タプル < マップ < リスト < バイナリ、と順番が決まっている。" do
    assert Enum.max([1, :a]) == __(:a)
    assert Enum.sort(["文字列", 3, :a]) == __([3, :a, "文字列"])
  end

  drill "タプル", "決まった数の値の組。位置で読み、put_elem は新しいタプルを返す。" do
    point = {3, 4}
    assert elem(point, 0) == __(3)
    assert tuple_size(point) == __(2)
    assert put_elem(point, 0, 9) == __({9, 4})
    assert point == __({3, 4})
  end

  drill "範囲", "両端を含む。間隔は // で指定する。" do
    assert Enum.to_list(1..4) == __([1, 2, 3, 4])
    assert Enum.to_list(10..1//-3) == __([10, 7, 4, 1])
    assert 5 in 1..10//2 == __(true)
    assert 6 in 1..10//2 == __(false)
  end

  drill "端数の処理", "round と trunc は整数を、Float.round は小数を返す。" do
    assert round(2.5) === __(3)
    assert trunc(-2.7) === __(-2)
    assert Float.round(3.14159, 2) === __(3.14)
  end

  drill "if は式", "if も値を返す。else がなく、条件が偽なら nil になる。" do
    count = Enum.random([3])
    assert if(count > 1, do: "複数") == __("複数")
    assert if(count > 5, do: "多い") == __(nil)
  end

  drill "cond は上から順に試す", "最初に真になった節の値を返す。" do
    grade = fn score ->
      cond do
        score >= 80 -> "A"
        score >= 60 -> "B"
        true -> "C"
      end
    end

    assert grade.(95) == __("A")
    assert grade.(60) == __("B")
    assert grade.(10) == __("C")
  end
end
