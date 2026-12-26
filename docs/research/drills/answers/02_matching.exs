defmodule Drill.Matching do
  use Drill, title: "束縛とパターンマッチ", chapter: 3

  drill "名前の付け直し", "x は新しい値を指す。前の値は変わらず、y に残っている。" do
    x = 1
    y = x
    x = x + 10
    assert x == __(11)
    assert y == __(1)
  end

  drill "関数が覚える値", "無名関数は、作られた時点の値を覚える。" do
    x = 1
    show = fn -> x end
    x = 2
    assert show.() == __(1)
    assert x == __(2)
  end

  drill "ブロックの外には出ない", "if の中で束縛しても、外の名前は変わらない。" do
    status = "受付中"

    if String.length(status) == 3 do
      status = "終了"
      assert status == "終了"
    end

    assert status == __("受付中")
  end

  drill "結果を受け取る", "if の値を束縛すれば、外で使える。" do
    status = "受付中"
    status = if status == "受付中", do: "終了", else: status
    assert status == __("終了")
  end

  drill "タプルを分解する", "左の形に合わせて、変数が束縛される。" do
    {name, votes} = {"カレー", 3}
    assert name == __("カレー")
    assert votes == __(3)
  end

  drill "形が合わないとき", "= の左右が合わないと、MatchError になる。" do
    result = Enum.random([{:error, :not_found}])

    assert_raise __(MatchError), fn ->
      {:ok, _value} = result
    end
  end

  drill "先頭と残り", "[先頭 | 残り] で分ける。残りは必ずリストになる。" do
    [first | rest] = [1, 2, 3]
    assert first == __(1)
    assert rest == __([2, 3])
    [_only | none] = ["1つだけ"]
    assert none == __([])
  end

  drill "先頭の2つ", "| の左には、複数の要素を書ける。" do
    [a, b | rest] = [10, 20, 30, 40]
    assert a + b == __(30)
    assert rest == __([30, 40])
  end

  drill "無視する", "_ は何にでも合い、束縛しない。" do
    {_, second, _} = {:a, :b, :c}
    assert second == __(:b)
  end

  drill "同じ名前は同じ値", "1つのパターンに同じ変数が2回出たら、同じ値のときだけ合う。" do
    same? = fn
      {x, x} -> true
      _ -> false
    end

    assert same?.({1, 1}) == __(true)
    assert same?.({1, 2}) == __(false)
  end

  drill "ピン演算子", "^ を付けると、束縛し直さずに、今の値と比べる。" do
    expected = 1

    answer =
      case 2 do
        ^expected -> "同じ"
        _ -> "違う"
      end

    assert answer == __("違う")
  end

  drill "ピンを忘れると", "^ がない変数は何にでも合い、新しく束縛される。" do
    expected = 1

    got =
      case 2 do
        expected -> expected
      end

    assert got == __(2)
    assert expected == __(1)
  end

  drill "マップの一部に合わせる", "書いたキーだけを見る。ほかのキーがあっても合う。" do
    %{title: title} = %{title: "昼食", votes: 3}
    assert title == __("昼食")
  end

  drill "空のマップのパターン", "%{} はどのマップにも合う。空かどうかは == で比べる。" do
    kind = fn
      %{} -> "マップ"
      _ -> "その他"
    end

    assert kind.(%{a: 1}) == __("マップ")
    assert %{a: 1} == %{} == __(false)
  end

  drill "空のリストのパターン", "[] は、空のリストだけに合う。マップとは違う。" do
    kind = fn
      [] -> "空"
      [_ | _] -> "1つ以上"
    end

    assert kind.([]) == __("空")
    assert kind.([nil]) == __("1つ以上")
  end

  drill "入れ子を一度に分解する", "深い場所の値も、1つのパターンで取り出せる。" do
    response = {:ok, %{poll: %{options: ["カレー", "寿司"]}}}
    {:ok, %{poll: %{options: [first | _]}}} = response
    assert first == __("カレー")
  end

  drill "全体と部分を同時に", "パターン = 変数 で、分解しながら全体も受け取れる。" do
    describe = fn {:ok, value} = whole -> {value, whole} end
    assert describe.({:ok, 1}) == __({1, {:ok, 1}})
  end

  drill "ガード", "when で条件を足す。上の節から順に試される。" do
    size = fn
      n when is_integer(n) and n > 100 -> "大"
      n when is_integer(n) -> "小"
      _ -> "数ではない"
    end

    assert size.(500) == __("大")
    assert size.(5) == __("小")
    assert size.("500") == __("数ではない")
  end

  drill "どの節にも合わないとき", "case では CaseClauseError になる。" do
    value = Enum.random([:unknown])

    assert_raise __(CaseClauseError), fn ->
      case value do
        :open -> 1
        :closed -> 2
      end
    end
  end

  drill "文字列の先頭に合わせる", "<> の左が決まった文字列なら、残りを取り出せる。" do
    "poll:" <> id = "poll:42"
    assert id == __("42")
  end

  drill "match?/2", "合うかどうかだけを真偽値で返す。絞り込みに便利である。" do
    results = [{:ok, 1}, {:error, :x}, {:ok, 2}]
    assert Enum.count(results, &match?({:ok, _}, &1)) == __(2)
  end

  drill "自分で書く", "形ごとに節を分け、名前だけを取り出す。" do
    name_of = fn
      {:user, _id, %{name: name}} -> __(name)
      {:guest, name} -> __(name)
      _ -> "不明"
    end

    assert name_of.({:user, 1, %{name: "花子", age: 20}}) == "花子"
    assert name_of.({:guest, "太郎"}) == "太郎"
    assert name_of.(:robot) == "不明"
  end
end
