poll = {"昼食", ["カレー", "寿司"]}
votes = [{"花子", "寿司"}, {"太郎", "カレー"}]

{title, [first, second]} = poll
IO.puts("#{title}: #{first}か#{second}")

# 新しい票を先頭に足した、別のリストを作る
new_votes = [{"次郎", "寿司"} | votes]
IO.inspect(new_votes, label: "新しい票")
IO.puts("元の票は#{length(votes)}件のまま")

[{voter, option} | _] = new_votes
IO.puts("最後に投票したのは#{voter}（#{option}）")
