ExUnit.start()

defmodule Age do
  def parse(text) do
    case Integer.parse(text) do
      {age, ""} when age in 0..120 -> {:ok, age}
      {_age, ""} -> {:error, :out_of_range}
      _ -> {:error, :not_a_number}
    end
  end
end

defmodule AgeTest do
  use ExUnit.Case, async: true

  describe "parse/1" do
    test "範囲の両端を受け入れる" do
      assert Age.parse("0") == {:ok, 0}
      assert Age.parse("120") == {:ok, 120}
    end

    test "範囲の1つ外を断る" do
      assert Age.parse("-1") == {:error, :out_of_range}
      assert Age.parse("121") == {:error, :out_of_range}
    end

    test "数でない文字を断る" do
      for text <- ["", "二十", "20歳"] do
        assert Age.parse(text) == {:error, :not_a_number}
      end
    end
  end
end
