defmodule QuickPoll.StoreTest do
  use QuickPoll.DataCase, async: false

  alias QuickPoll.{Poll, Repo, Store}
  alias QuickPoll.Store.VoteRecord

  defp create!(options \\ "カレー\n寿司") do
    {:ok, record} = Store.create(%{title: "昼食", options_text: options})
    record.id
  end

  test "入力の誤りは、チェンジセットに集まる" do
    assert {:error, changeset} =
             Store.create(%{title: "", options_text: "カレー"})

    assert errors_on(changeset) == %{
             title: ["を入力してください"],
             options_text: ["は2つ以上必要です"]
           }
  end

  test "長すぎる選択肢を断る" do
    text = String.duplicate("あ", 51) <> "\n寿司"

    assert {:error, changeset} =
             Store.create(%{title: "昼食", options_text: text})

    assert errors_on(changeset).options_text == ["は1つ50文字までです"]
  end

  test "空行と重複を除き、書いた順に保存する" do
    {:ok, poll} = Store.load(create!("寿司\n\n カレー \n寿司\n"))
    assert poll.options == ["寿司", "カレー"]
  end

  test "同じ人の票は1行のまま、選び直しになる" do
    id = create!()
    :ok = Store.save_vote(id, "花子", "カレー")
    :ok = Store.save_vote(id, "花子", "寿司")

    assert Repo.aggregate(VoteRecord, :count) == 1
    {:ok, poll} = Store.load(id)
    assert Poll.results(poll) == [{"寿司", 1}, {"カレー", 0}]
  end

  test "置き換えを指定しなければ、データベースが2票目を断る" do
    id = create!()
    :ok = Store.save_vote(id, "花子", "カレー")
    vote = Repo.one!(VoteRecord)

    assert_raise Ecto.ConstraintError, fn ->
      Repo.insert!(%VoteRecord{
        poll_id: id,
        voter: "花子",
        option_id: vote.option_id
      })
    end
  end

  test "形の正しくないidも、見つからないとして扱う" do
    assert Store.load("abc") == {:error, :not_found}
    assert Store.load(Ecto.UUID.generate()) == {:error, :not_found}
  end
end
