defmodule QuickPoll.Store do
  @moduledoc """
  データベースとの境界。

  表の行（Record）と、計算に使う`QuickPoll.Poll`を、ここで変換する。
  """
  import Ecto.Query

  alias QuickPoll.{Poll, Repo}
  alias QuickPoll.Store.{OptionRecord, PollRecord, VoteRecord}

  def change(attrs \\ %{}),
    do: PollRecord.changeset(%PollRecord{}, attrs)

  def create(attrs), do: attrs |> change() |> Repo.insert()

  def list_recent(limit \\ 20) do
    Repo.all(
      from p in PollRecord,
        order_by: [desc: p.inserted_at, desc: p.id],
        limit: ^limit
    )
  end

  @doc "表の行から、投票を組み立て直す。"
  def load(id) do
    # 利用者が打ち込んだURLなので、形の正しくないidも来る
    with {:ok, id} <- Ecto.UUID.cast(id),
         %PollRecord{} = record <- Repo.get(PollRecord, id) do
      {:ok,
       record |> Repo.preload([:options, votes: :option]) |> to_poll()}
    else
      _ -> {:error, :not_found}
    end
  end

  @doc "票を保存する。同じ人の票があれば、選び直しとして置き換える。"
  def save_vote(poll_id, voter, label) do
    option =
      Repo.one!(
        from o in OptionRecord,
          where: o.poll_id == ^poll_id and o.label == ^label
      )

    Repo.insert!(
      %VoteRecord{poll_id: poll_id, voter: voter, option_id: option.id},
      on_conflict: {:replace, [:option_id, :updated_at]},
      conflict_target: [:poll_id, :voter]
    )

    :ok
  end

  def save_closed(poll_id) do
    {1, _} =
      Repo.update_all(from(p in PollRecord, where: p.id == ^poll_id),
        set: [status: :closed]
      )

    :ok
  end

  defp to_poll(record) do
    %Poll{
      title: record.title,
      status: record.status,
      options: Enum.map(record.options, & &1.label),
      votes: Map.new(record.votes, &{&1.voter, &1.option.label})
    }
  end
end
