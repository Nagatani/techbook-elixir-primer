defmodule Label do
  def show({option, 0}), do: "#{option}: まだ票がありません"

  def show({option, votes}) when votes > 0 do
    count = Integer.to_string(votes)
    "#{option}: #{count}票"
  end

  def total([]), do: 0
  def total([{_option, votes} | rest]), do: votes + total(rest)
end

# Erlangのファイルをコンパイルして、読み込む
{:ok, :label, code} = :compile.file(~c"label.erl", [:binary])
{:module, :label} = :code.load_binary(:label, ~c"label.erl", code)

results = [{"寿司", 3}, {"そば", 0}]
for result <- results, do: IO.puts(:label.show(result))
IO.puts("合計: #{:label.total(results)}")

same? =
  Enum.map(results, &Label.show/1) == Enum.map(results, &:label.show/1)

IO.inspect(same?, label: "Elixirで書いたものと同じ結果")
