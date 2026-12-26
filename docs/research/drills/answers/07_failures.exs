defmodule Drill.Failures do
  use Drill, title: "失敗の扱い方", chapter: 7

  defmodule Vote do
    @options ["カレー", "寿司"]

    def parse_count(text) do
      case Integer.parse(text) do
        {n, ""} when n > 0 -> {:ok, n}
        {_, ""} -> {:error, :not_positive}
        _ -> {:error, :not_a_number}
      end
    end

    def check_option(option) when option in @options, do: {:ok, option}
    def check_option(_), do: {:error, :unknown_option}

    def build(params) do
      with {:ok, option} <- check_option(params["option"]),
           {:ok, count} <- parse_count(params["count"]) do
        {:ok, %{option: option, count: count}}
      end
    end

    def build!(params) do
      case build(params) do
        {:ok, vote} -> vote
        {:error, reason} -> raise ArgumentError, "投票が不正: #{reason}"
      end
    end
  end

  drill "成功と失敗を値で返す", "タプルの先頭のアトムで、結果の種類を表す。" do
    assert Vote.parse_count("3") == __({:ok, 3})
    assert Vote.parse_count("0") == __({:error, :not_positive})
    assert Vote.parse_count("3票") == __({:error, :not_a_number})
  end

  drill "with が成功したとき", "すべての <- が合うと、do の値になる。" do
    params = %{"option" => "カレー", "count" => "2"}
    assert Vote.build(params) == __({:ok, %{option: "カレー", count: 2}})
  end

  drill "with が途中で合わないとき",
        "合わなかった値が、そのまま with の値になる。残りは実行されない。" do
    params = %{"option" => "ラーメン", "count" => "abc"}
    assert Vote.build(params) == __({:error, :unknown_option})
    params = %{"option" => "寿司", "count" => "abc"}
    assert Vote.build(params) == __({:error, :not_a_number})
  end

  drill "with の else", "合わなかった値を、別の形に変えられる。" do
    status = fn result ->
      with {:ok, n} <- result do
        "#{n}件"
      else
        {:error, :empty} -> "0件"
        {:error, _} -> "失敗"
      end
    end

    assert status.({:ok, 3}) == __("3件")
    assert status.({:error, :empty}) == __("0件")
    assert status.({:error, :timeout}) == __("失敗")
  end

  drill "! の付いた関数", "失敗すると例外を投げる。成功なら値だけを返す。" do
    good = %{"option" => "寿司", "count" => "1"}
    bad = %{"option" => "寿司", "count" => "x"}
    assert Vote.build!(good) == __(%{option: "寿司", count: 1})
    assert_raise __(ArgumentError), fn -> Vote.build!(bad) end
  end

  drill "標準ライブラリの約束", "fetch は値で、fetch! は例外で失敗を伝える。" do
    poll = Map.new(title: "昼食")
    assert Map.fetch(poll, :owner) == __(:error)
    assert_raise __(KeyError), fn -> Map.fetch!(poll, :owner) end
  end

  drill "ファイルの読み込み", "失敗の理由はアトムで返る。:enoent は「ない」の意味。" do
    assert File.read("存在しない.txt") == __({:error, :enoent})
  end

  drill "rescue", "例外を値に変える。どの例外を受けるかを書く。" do
    parse = fn text ->
      try do
        {:ok, String.to_integer(text)}
      rescue
        ArgumentError -> {:error, :invalid}
      end
    end

    assert parse.("5") == __({:ok, 5})
    assert parse.("五") == __({:error, :invalid})
  end

  drill "after", "成功しても失敗しても実行される。戻り値には影響しない。" do
    result =
      try do
        :done
      after
        send(self(), :closed)
        :ignored
      end

    assert result == __(:done)
    assert_received :closed
  end

  defmodule ClosedError do
    defexception [:title]
    def message(error), do: "「#{error.title}」は終了しました"
  end

  drill "例外を作る", "例外は構造体で、message/1 が説明を返す。" do
    error =
      assert_raise ClosedError, fn ->
        raise ClosedError, title: "昼食"
      end

    assert error.title == __("昼食")
    assert Exception.message(error) == __("「昼食」は終了しました")
  end

  drill "最初の失敗で止める", "reduce_while で、成功した値を集めながら進む。" do
    parse_all = fn texts ->
      texts
      |> Enum.reduce_while({:ok, []}, fn text, {:ok, acc} ->
        case Vote.parse_count(text) do
          {:ok, n} -> {:cont, {:ok, [n | acc]}}
          error -> {:halt, error}
        end
      end)
      |> then(fn
        {:ok, list} -> {:ok, Enum.reverse(list)}
        error -> error
      end)
    end

    assert parse_all.(["1", "2"]) == __({:ok, [1, 2]})
    assert parse_all.(["1", "x", "0"]) == __({:error, :not_a_number})
  end

  drill "成功と失敗を分ける", "すべて処理してから、成功と失敗に分ける。" do
    results = Enum.map(["1", "x", "2"], &Vote.parse_count/1)
    {ok, bad} = Enum.split_with(results, &match?({:ok, _}, &1))
    assert ok == __([{:ok, 1}, {:ok, 2}])
    assert length(bad) == __(1)
  end

  drill "nil を先へ流さない",
        "見つからないことを、その場で失敗の値に変える。" do
    find = fn polls, id ->
      case Enum.find(polls, &(&1.id == id)) do
        nil -> __({:error, :not_found})
        poll -> {:ok, poll}
      end
    end

    polls = [%{id: 1}]
    assert find.(polls, 1) == {:ok, %{id: 1}}
    assert find.(polls, 9) == {:error, :not_found}
  end

  drill "自分で書く", "with を使い、2つの文字列を数に変えて足す。" do
    add = fn a, b ->
      with {:ok, x} <- Vote.parse_count(a),
           {:ok, y} <- Vote.parse_count(b) do
        __({:ok, x + y})
      end
    end

    assert add.("1", "2") == {:ok, 3}
    assert add.("1", "x") == {:error, :not_a_number}
  end
end
