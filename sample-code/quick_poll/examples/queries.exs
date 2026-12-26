Code.require_file("support.exs", __DIR__)
path = Example.start("queries")

import Ecto.Query
alias QuickPoll.{Repo, Store}
alias QuickPoll.Store.{PollRecord, VoteRecord}

{:ok, %{id: id}} =
  Store.create(%{title: "昼食", options_text: "カレー\n寿司"})

for {voter, option} <- [{"花子", "寿司"}, {"太郎", "寿司"}],
    do: Store.save_vote(id, voter, option)

# 関連は、頼まなければ読み込まれない
poll = Repo.get!(PollRecord, id)
IO.inspect(Ecto.assoc_loaded?(poll.options), label: "読み込み済みか")
poll = Repo.preload(poll, :options)
IO.inspect(Enum.map(poll.options, & &1.label), label: "選択肢")

# クエリは値なので、あとから条件を足せる
votes = from v in VoteRecord, where: v.poll_id == ^id
IO.inspect(Repo.aggregate(votes, :count), label: "全員の票")
one = from v in votes, where: v.voter == ^"花子"
IO.inspect(Repo.aggregate(one, :count), label: "花子の票")

by_option =
  from v in votes,
    join: o in assoc(v, :option),
    group_by: o.label,
    select: {o.label, count(v.id)}

IO.inspect(Repo.all(by_option), label: "集計")
Example.remove(path)
