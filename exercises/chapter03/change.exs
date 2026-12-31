# 課題3: 投票の取り消し {:cancel, 投票者} にも答えるようにする

describe = fn message ->
  case message do
    {:vote, voter, option} -> "#{voter}が#{option}に投票"
    _ -> "知らない知らせ"
  end
end

IO.puts(describe.({:vote, "花子", "寿司"}))
IO.puts(describe.({:cancel, "花子"}))
IO.puts(describe.({:vote, "太郎", ""}))
