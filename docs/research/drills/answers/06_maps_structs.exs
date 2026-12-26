defmodule Drill.MapsStructs do
  use Drill, title: "マップと構造体", chapter: 6

  drill "読み方の違い", "[] は無いキーで nil を返し、点は KeyError になる。" do
    poll = Map.new(title: "昼食")
    assert poll[:title] == __("昼食")
    assert poll[:owner] == __(nil)

    assert_raise __(KeyError), fn ->
      poll.owner
    end
  end

  drill "無いことを区別する", "fetch は、キーがないことと、値が nil であることを区別する。" do
    user = %{nick: nil}
    assert Map.fetch(user, :nick) == __({:ok, nil})
    assert Map.fetch(user, :age) == __(:error)
    assert Map.get(user, :age, 0) == __(0)
  end

  drill "既定値と nil", "get の既定値は、キーがないときだけ使われる。" do
    assert Map.get(%{nick: nil}, :nick, "名無し") == __(nil)
  end

  drill "文字列のキー", "\"a\" と :a は別のキーである。" do
    params = %{"title" => "昼食"}
    assert params["title"] == __("昼食")
    assert params[:title] == __(nil)
  end

  drill "足す、更新する", "put は足すことも更新もできる。元のマップは変わらない。" do
    a = %{x: 1}
    b = Map.put(a, :y, 2)
    assert b == __(%{x: 1, y: 2})
    assert a == __(%{x: 1})
  end

  drill "更新の構文", "%{m | k: v} は、あるキーだけを更新できる。" do
    poll = Map.new(votes: 1)
    assert %{poll | votes: 2} == __(%{votes: 2})

    assert_raise __(KeyError), fn ->
      %{poll | vote: 2}
    end
  end

  drill "数え上げる", "update は、無ければ初期値を入れ、有れば関数で変える。" do
    tally = %{"カレー" => 1}
    assert Map.update(tally, "カレー", 1, &(&1 + 1)) == __(%{"カレー" => 2})

    assert Map.update(tally, "寿司", 1, &(&1 + 1)) ==
             __(%{"カレー" => 1, "寿司" => 1})
  end

  drill "合わせる", "同じキーは右側が勝つ。関数を渡すと、両方の値から決められる。" do
    a = %{x: 1, y: 1}
    b = %{y: 5}
    assert Map.merge(a, b) == __(%{x: 1, y: 5})

    assert Map.merge(a, b, fn _k, v1, v2 -> v1 + v2 end) ==
             __(%{x: 1, y: 6})
  end

  drill "一部を選ぶ", "take は選んだキーを残し、drop は除く。" do
    user = %{id: 1, name: "花子", password: "secret"}
    assert Map.take(user, [:id]) == __(%{id: 1})
    assert Map.drop(user, [:password]) == __(%{id: 1, name: "花子"})
  end

  drill "深い場所の更新", "put_in や update_in は、途中のマップもまとめて作り直す。" do
    state = %{poll: %{votes: %{a: 1}}}
    new = update_in(state.poll.votes.a, &(&1 + 1))
    assert new.poll.votes.a == __(2)
    assert state.poll.votes.a == __(1)
  end

  drill "マップを繰り返す", "要素は {キー, 値} のタプルになる。" do
    doubled = Map.new(%{a: 1, b: 2}, fn {k, v} -> {k, v * 2} end)
    assert doubled == __(%{a: 2, b: 4})
  end

  drill "キーワードリスト", "2要素のタプルのリスト。同じキーがあれば、最初の値を読む。" do
    assert [a: 1, b: 2] == __([{:a, 1}, {:b, 2}])
    options = [size: 1, size: 2]
    assert options[:size] == __(1)
    assert Keyword.get_values(options, :size) == __([1, 2])
  end

  drill "順番の違い", "マップは順番を区別せず、キーワードリストは区別する。" do
    assert %{a: 1, b: 2} == %{b: 2, a: 1} == __(true)
    assert [a: 1, b: 2] == [b: 2, a: 1] == __(false)
  end

  defmodule Poll do
    @enforce_keys [:title]
    defstruct [:title, status: :open, votes: %{}]

    def new(title), do: %__MODULE__{title: title}

    def vote(%__MODULE__{status: :open} = poll, option) do
      votes = Map.update(poll.votes, option, 1, &(&1 + 1))
      {:ok, %{poll | votes: votes}}
    end

    def vote(%__MODULE__{}, _option), do: {:error, :closed}
    def close(%__MODULE__{} = poll), do: %{poll | status: :closed}
  end

  drill "構造体と既定値", "指定しなかった項目には、既定値が入る。" do
    poll = Poll.new("昼食")
    assert poll.title == __("昼食")
    assert poll.status == __(:open)
    assert poll.votes == __(%{})
  end

  drill "変換は新しい値を返す", "close しても、元の poll は受付中のままである。" do
    poll = Poll.new("昼食")
    closed = Poll.close(poll)
    assert closed.status == __(:closed)
    assert poll.status == __(:open)
  end

  drill "業務の決まりを関数で守る", "終了した投票は、vote の2番目の節に合う。" do
    poll = Poll.new("昼食")
    {:ok, poll} = Poll.vote(poll, "カレー")
    assert poll.votes == __(%{"カレー" => 1})
    assert Poll.vote(Poll.close(poll), "寿司") == __({:error, :closed})
  end

  drill "構造体はマップでもある", "is_map は true。ただし [] では読めない。" do
    poll = Poll.new("昼食")
    assert is_map(poll) == __(true)
    assert is_struct(poll, Poll) == __(true)
    assert Map.from_struct(poll)[:title] == __("昼食")
    key = Enum.random([:title])
    value = Function.identity(poll)

    assert_raise __(UndefinedFunctionError), fn ->
      Access.get(value, key)
    end
  end

  drill "構造体のパターン", "型の名前で合わせる。普通のマップには合わない。" do
    kind = fn
      %Poll{} -> "投票"
      %{} -> "ただのマップ"
    end

    assert kind.(Poll.new("昼食")) == __("投票")
    assert kind.(%{title: "昼食"}) == __("ただのマップ")
  end

  drill "日付の比較", "< で比べず、専用の関数を使う。" do
    assert Date.compare(~D[2026-02-01], ~D[2026-01-31]) == __(:gt)
    assert Date.before?(~D[2026-01-31], ~D[2026-02-01]) == __(true)
    assert Date.diff(~D[2026-02-01], ~D[2026-01-31]) == __(1)
  end

  drill "自分で書く", "名前が一致する人の年齢を1つ増やしたリストを返す。" do
    people = [%{name: "花子", age: 20}, %{name: "太郎", age: 30}]

    birthday = fn people, name ->
      Enum.map(people, fn person ->
        __(
          if person.name == name,
            do: %{person | age: person.age + 1},
            else: person
        )
      end)
    end

    assert birthday.(people, "花子") ==
             [%{name: "花子", age: 21}, %{name: "太郎", age: 30}]
  end
end
