show = fn label, value -> IO.puts("#{label} => #{inspect(value)}") end

# 数と比較
show.("10 / 2", 10 / 2)
show.("div(10, 3)", div(10, 3))
show.("1 == 1.0", 1 == 1.0)
show.("1 === 1.0", 1 === 1.0)
show.("nil > 100", Enum.max([nil, 100]))

# 偽になるのは false と nil だけ
show.("0 は真か", if(0, do: "真", else: "偽"))
show.("空文字列は真か", if("", do: "真", else: "偽"))

# 日付の比較
early = ~D[2026-02-01]
late = ~D[2026-01-31]
show.("構造としての比較", Enum.max([early, late]))
show.("日付としての比較", Enum.max([early, late], Date))

# 文字列と文字リスト
show.("[72, 105]", [72, 105])
show.("同じ値か", [72, 105] == ~c"Hi")
show.("byte_size", byte_size("投票"))
show.("String.length", String.length("投票"))

# マップの空パターンは、どのマップにも合う
result =
  case %{id: 1} do
    %{} -> "合う"
  end

show.("%{} と %{id: 1}", result)

# 無いキーの読み方で、失敗のしかたが変わる
poll = %{title: "昼食"}
show.("poll[:titel]", poll[:titel])

try do
  Map.fetch!(poll, :titel)
rescue
  e in KeyError -> show.("Map.fetch!", e.__struct__)
end

# if の中の束縛は外に出ない
status = "受付中"

if true do
  status = "終了"
  show.("if の中", status)
end

show.("if の外", status)
