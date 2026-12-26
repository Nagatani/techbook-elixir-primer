defmodule Drill.Collections do
  use Drill, title: "コレクションと繰り返し", chapter: 5

  drill "変換する", "map は、要素の数が同じ新しいリストを返す。" do
    assert Enum.map([1, 2, 3], fn n -> n * n end) == __([1, 4, 9])
  end

  drill "選ぶ、除く", "filter は真の要素を残し、reject は真の要素を除く。" do
    assert Enum.filter(1..6, &(rem(&1, 2) == 0)) == __([2, 4, 6])
    assert Enum.reject(1..6, &(rem(&1, 2) == 0)) == __([1, 3, 5])
  end

  drill "1つにまとめる", "reduce は、要素と途中の結果を受け取り、次の結果を返す。" do
    assert Enum.reduce([1, 2, 3], 0, fn n, acc -> acc + n end) == __(6)
  end

  drill "まとめる順番", "左から順に処理する。先頭に足すので、逆順になる。" do
    result = Enum.reduce([1, 2, 3], [], fn n, acc -> [n | acc] end)
    assert result == __([3, 2, 1])
  end

  drill "reduce を書く", "リストの中で、いちばん長い文字列を求める。" do
    words = ["a", "abc", "ab"]

    longest =
      Enum.reduce(words, "", fn word, acc ->
        __(
          if String.length(word) > String.length(acc),
            do: word,
            else: acc
        )
      end)

    assert longest == "abc"
  end

  drill "each の戻り値", "each は副作用のためのもの。結果は集まらない。" do
    assert Enum.each([1, 2], fn n -> n * 2 end) == __(:ok)
  end

  drill "外の変数は変わらない", "関数の中の束縛は外に伝わらない。sum や reduce を使う。" do
    total = 0

    Enum.each([1, 2, 3], fn n ->
      total = total + n
      total
    end)

    assert total == __(0)
    assert Enum.sum([1, 2, 3]) == __(6)
  end

  drill "数える", "count は条件を付けられる。frequencies は値ごとの数を返す。" do
    votes = ["カレー", "寿司", "カレー"]
    assert Enum.count(votes, &(&1 == "カレー")) == __(2)
    assert Enum.frequencies(votes) == __(%{"カレー" => 2, "寿司" => 1})
  end

  drill "グループに分ける", "キーを返す関数を渡す。3番目の引数で、値も変換できる。" do
    words = ["ab", "c", "de"]

    assert Enum.group_by(words, &String.length/1) ==
             __(%{1 => ["c"], 2 => ["ab", "de"]})
  end

  drill "並べ替え", "sort_by は、比べる値を返す関数を渡す。" do
    assert Enum.sort([3, 1, 2], :desc) == __([3, 2, 1])
    votes = [{"カレー", 1}, {"寿司", 5}]
    sorted = Enum.sort_by(votes, &elem(&1, 1), :desc)
    assert hd(sorted) == __({"寿司", 5})
  end

  drill "日付の並べ替え", "Date を渡すと、日付として比べる。" do
    dates = [~D[2026-02-01], ~D[2026-01-31]]
    assert Enum.sort(dates, Date) == __([~D[2026-01-31], ~D[2026-02-01]])
    assert Enum.sort(dates) == __([~D[2026-02-01], ~D[2026-01-31]])
  end

  drill "探す", "find は最初に見つけた要素か nil を返す。" do
    assert Enum.find([1, 5, 8], &(&1 > 3)) == __(5)
    assert Enum.find([1, 5, 8], &(&1 > 10)) == __(nil)
  end

  drill "すべて、どれか", "空のリストでは、all? は true、any? は false になる。" do
    assert Enum.all?([2, 4], &(rem(&1, 2) == 0)) == __(true)
    assert Enum.any?([], &(&1 > 0)) == __(false)
    assert Enum.all?([], &(&1 > 0)) == __(true)
  end

  drill "組にする", "zip は短いほうに合わせる。with_index は番号を付ける。" do
    assert Enum.zip([1, 2, 3], [:a, :b]) == __([{1, :a}, {2, :b}])
    assert Enum.with_index(["x", "y"]) == __([{"x", 0}, {"y", 1}])
  end

  drill "まとめて区切る", "chunk_every は、決まった数ずつに分ける。" do
    assert Enum.chunk_every([1, 2, 3, 4, 5], 2) ==
             __([[1, 2], [3, 4], [5]])
  end

  drill "平らにする", "flat_map は、返したリストをつなげて1つにする。" do
    assert Enum.flat_map([1, 2], fn n -> [n, n * 10] end) ==
             __([1, 10, 2, 20])
  end

  drill "リストの先頭に足す", "先頭への追加は、元のリストを使い回すので速い。" do
    rest = [2, 3]
    assert [1 | rest] == __([1, 2, 3])
    assert rest ++ [4] == __([2, 3, 4])
    assert [1, 2, 2, 3] -- [2] == __([1, 2, 3])
  end

  drill "for は値を返す", "for は、結果を集めたリストを返す式である。" do
    assert for(n <- 1..3, do: n * 2) == __([2, 4, 6])
  end

  drill "for の組み合わせと条件", "生成元を並べると総当たりになり、条件で絞れる。" do
    pairs = for x <- 1..3, y <- 1..3, x < y, do: {x, y}
    assert pairs == __([{1, 2}, {1, 3}, {2, 3}])
  end

  drill "for と into", "集める先を選べる。" do
    squares = for n <- 1..3, into: %{}, do: {n, n * n}
    assert squares == __(%{1 => 1, 2 => 4, 3 => 9})
  end

  drill "for はパターンで選ぶ", "合わない要素は、エラーにならずに飛ばされる。" do
    results = [{:ok, 1}, {:error, :x}, {:ok, 3}]
    assert for({:ok, n} <- results, do: n) == __([1, 3])
  end

  defmodule MyList do
    def len([]), do: 0
    def len([_ | rest]), do: 1 + len(rest)

    def sum(list), do: sum(list, 0)
    defp sum([], acc), do: acc
    defp sum([n | rest], acc), do: sum(rest, acc + n)
  end

  drill "再帰を読む", "空のリストで止まり、それ以外は残りについて自分を呼ぶ。" do
    assert MyList.len([:a, :b, :c]) == __(3)
    assert MyList.sum([1, 2, 3]) == __(6)
    assert MyList.sum([]) == __(0)
  end

  defmodule Doubler do
    def run([]), do: []
    def run([n | rest]), do: __([n * 2 | run(rest)])
  end

  drill "再帰を書く", "すぐ上の Doubler.run/1 を完成させ、全要素を2倍にする。" do
    assert Doubler.run([1, 2, 3]) == [2, 4, 6]
  end

  drill "遅延", "Stream は、必要になるまで計算しない。" do
    parent = self()

    stream =
      Stream.map(1..1_000_000, fn n ->
        send(parent, :called)
        n * 2
      end)

    refute_received :called
    assert Enum.take(stream, 2) == __([2, 4])

    {:message_queue_len, calls} =
      Process.info(self(), :message_queue_len)

    assert calls == __(2)
  end

  drill "終わりのない列", "iterate は、前の値から次の値を作り続ける。" do
    powers = Stream.iterate(1, &(&1 * 2))
    assert Enum.take(powers, 5) == __([1, 2, 4, 8, 16])
    assert Enum.find(powers, &(&1 > 100)) == __(128)
  end

  drill "途中で止める", "reduce_while は、:halt を返すと終わる。" do
    result =
      Enum.reduce_while(1..100, 0, fn n, sum ->
        if sum + n > 10, do: {:halt, sum}, else: {:cont, sum + n}
      end)

    assert result == __(10)
  end

  drill "変換しながらまとめる", "map_reduce は、変換した列と、まとめた結果の両方を返す。" do
    result =
      Enum.map_reduce([1, 2, 3], 0, fn n, acc -> {n * 2, acc + n} end)

    assert result == __({[2, 4, 6], 6})
  end

  drill "MapSet", "重複しない集まり。順番には頼らない。" do
    a = MapSet.new([1, 2, 2, 3])
    b = MapSet.new([3, 4])
    assert MapSet.size(a) == __(3)
    assert MapSet.member?(a, 2) == __(true)
    assert MapSet.intersection(a, b) == __(MapSet.new([3]))
  end
end
