describe = fn message ->
  case message do
    {:vote, voter, option} -> "#{voter}が#{option}に投票"
    {:close, votes} when votes == 0 -> "票がないまま終了"
    {:close, votes} -> "#{votes}票で終了"
    _ -> "知らない知らせ"
  end
end

IO.puts(describe.({:vote, "花子", "寿司"}))
IO.puts(describe.({:close, 0}))
IO.puts(describe.({:close, 12}))
IO.puts(describe.(:hello))
