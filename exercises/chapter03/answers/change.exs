describe = fn message ->
  case message do
    # 狭い条件を、先に書く
    {:vote, voter, ""} -> "#{voter}の票は空欄"
    {:vote, voter, option} -> "#{voter}が#{option}に投票"
    {:cancel, voter} -> "#{voter}が取り消し"
    _ -> "知らない知らせ"
  end
end

IO.puts(describe.({:vote, "花子", "寿司"}))
IO.puts(describe.({:cancel, "花子"}))
IO.puts(describe.({:vote, "太郎", ""}))
