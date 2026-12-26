# コードは、タプルとリストでできたデータとして表される（16章）
IO.inspect(quote(do: 1 + 2), label: "1 + 2")
IO.inspect(quote(do: vote(poll, "寿司")), label: "関数の呼び出し")

# データなので、組み立てたり、文字列に戻したりできる
code = {:+, [], [1, {:*, [], [2, 3]}]}
IO.puts("組み立てたコード: #{Macro.to_string(code)}")
{value, _} = Code.eval_quoted(code)
IO.puts("実行した結果: #{value}")

# if も |> もマクロ。コンパイルのときに、別のコードに置き換わる
show = fn label, code ->
  expanded = Macro.expand_once(code, __ENV__)
  IO.puts("\n#{label}\n#{Macro.to_string(expanded)}")
end

show.("if の正体", quote(do: if(open?, do: :vote, else: :closed)))
show.("|> の正体", quote(do: votes |> Map.values() |> Enum.frequencies()))
