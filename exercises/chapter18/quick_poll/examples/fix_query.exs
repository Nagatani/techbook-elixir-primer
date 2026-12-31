# 課題2: 花子の票だけを数えたい。1か所だけ直す
#
#   mix run --no-start examples/fix_query.exs
Code.require_file("support.exs", __DIR__)
path = Example.start("fix_query")

import Ecto.Query
alias QuickPoll.{Repo, Store}
alias QuickPoll.Store.VoteRecord

{:ok, %{id: id}} =
  Store.create(%{title: "昼食", options_text: "カレー\n寿司"})

for {voter, option} <- [{"花子", "寿司"}, {"太郎", "寿司"}],
    do: Store.save_vote(id, voter, option)

voter = "花子"
query = from(v in VoteRecord, where: v.voter == voter)
IO.inspect(Repo.aggregate(query, :count), label: "花子の票")

Example.remove(path)
