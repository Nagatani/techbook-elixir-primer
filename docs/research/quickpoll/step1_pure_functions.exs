# 1段階目: 純粋な関数だけで、投票の決まりをすべて書く（6、7章）
Code.require_file("lib/poll.exs", __DIR__)

{:ok, poll} = Poll.new("昼食", ["カレー", "寿司"])
{:ok, poll} = Poll.vote(poll, "花子", "カレー")
{:ok, poll} = Poll.vote(poll, "太郎", "カレー")
{:ok, poll} = Poll.vote(poll, "太郎", "寿司")
IO.inspect(Poll.results(poll), label: "結果")

IO.inspect(Poll.vote(poll, "次郎", "ラーメン"), label: "無い選択肢")
IO.inspect(Poll.vote(Poll.close(poll), "次郎", "寿司"), label: "終了後")
IO.inspect(Poll.new("夕食", ["鍋"]), label: "選択肢が1つ")

# 足りないもの: ほかの人と、同じ投票を共有できない
