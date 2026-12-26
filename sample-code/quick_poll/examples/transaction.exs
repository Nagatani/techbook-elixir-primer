Code.require_file("support.exs", __DIR__)
path = Example.start("transaction")

import Ecto.Query
alias Ecto.Multi
alias QuickPoll.{Repo, Store}
alias QuickPoll.Store.{PollRecord, VoteRecord}

{:ok, %{id: id}} =
  Store.create(%{title: "昼食", options_text: "カレー\n寿司"})

:ok = Store.save_vote(id, "花子", "寿司")
poll = from p in PollRecord, where: p.id == ^id
votes = from v in VoteRecord, where: v.poll_id == ^id

# 票を消してから、締め切り済みなら受付中に戻す
reset =
  Multi.new()
  |> Multi.delete_all(:votes, votes)
  |> Multi.run(:check, fn repo, _done ->
    if repo.one!(poll).status == :closed,
      do: {:ok, :closed},
      else: {:error, :still_open}
  end)
  |> Multi.update_all(:poll, poll, set: [status: :open])

{:error, step, reason, _done} = Repo.transact(reset)
IO.inspect({step, reason}, label: "止まった手順")
IO.inspect(Repo.aggregate(votes, :count), label: "残っている票")

:ok = Store.save_closed(id)
{:ok, %{votes: {deleted, _}}} = Repo.transact(reset)
IO.inspect(deleted, label: "消した票")
Example.remove(path)
