# 合わなかったときに、右側にあった値を表示する
try_match = fn label, fun ->
  try do
    fun.()
    IO.puts("#{label}: 合った")
  rescue
    e in MatchError -> IO.puts("#{label}: 合わない #{inspect(e.term)}")
  end
end

check = fn pair, poll ->
  # 同じ名前を2回書くと、「2つが同じ値」という条件になる
  try_match.("同じ名前", fn -> {name, name} = pair end)

  # マップのパターンに書いたキーは、必ずなければならない
  try_match.("ないキー", fn -> %{limit: _limit} = poll end)
  try_match.("あるキー", fn -> %{title: _title} = poll end)
end

check.({"花子", "太郎"}, %{title: "昼食"})
