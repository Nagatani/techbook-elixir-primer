# 関数では書けないものだけを、マクロにする（16章）
defmodule Check do
  # 関数は、計算が済んだ値しか受け取れない
  def by_function(true), do: "成功"
  def by_function(false), do: "失敗: 理由はわからない"

  # マクロは、計算する前のコードを受け取れる
  defmacro by_macro({operator, _, [left, right]} = code) do
    text = Macro.to_string(code)

    quote do
      # 引数の式を2回計算しないように、先に変数へ入れる
      left = unquote(left)
      right = unquote(right)

      if unquote(operator)(left, right) do
        "成功"
      else
        "失敗: #{unquote(text)}（左は#{inspect(left)}、" <>
          "右は#{inspect(right)}）"
      end
    end
  end
end

defmodule Demo do
  require Check

  def run do
    votes = %{"花子" => "寿司"}
    left = "外側の変数"

    IO.puts("関数:   #{Check.by_function(map_size(votes) == 2)}")
    IO.puts("マクロ: #{Check.by_macro(map_size(votes) == 2)}")
    # マクロの中の left とは、混ざらない
    IO.puts("left は変わらない: #{left}")
  end
end

Demo.run()
