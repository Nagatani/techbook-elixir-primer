defmodule QuickPoll.Chapter18Test do
  use QuickPoll.DataCase, async: false

  alias QuickPoll.Store

  @attrs %{title: "昼食", options_text: "カレー\n寿司\nそば"}

  @tag :task3
  test "ranking/1は、0票の選択肢も含めて多い順に返す" do
    {:ok, %{id: id}} = Store.create(@attrs)

    for {voter, option} <- [
          {"花子", "寿司"},
          {"太郎", "寿司"},
          {"次郎", "そば"}
        ],
        do: Store.save_vote(id, voter, option)

    assert Store.ranking(id) == [{"寿司", 2}, {"そば", 1}, {"カレー", 0}]
  end

  @tag :task4
  test "未来の締め切りは保存できる" do
    at = DateTime.utc_now(:second) |> DateTime.add(1, :hour)
    assert {:ok, record} = Store.create(Map.put(@attrs, :closes_at, at))
    assert record.closes_at == at
  end

  @tag :task4
  test "過去の締め切りは断る" do
    at = DateTime.utc_now(:second) |> DateTime.add(-1, :hour)
    changeset = Store.change(Map.put(@attrs, :closes_at, at))
    assert errors_on(changeset).closes_at == ["は未来の日時にしてください"]
  end

  @tag :task4
  test "締め切りは、決めなくてもよい" do
    assert Store.change(@attrs).valid?
  end
end
