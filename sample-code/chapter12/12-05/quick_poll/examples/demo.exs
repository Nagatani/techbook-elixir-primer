Logger.configure(level: :none)

QuickPoll.open("lunch", "昼食", ["カレー", "寿司"])
QuickPoll.open("trip", "旅行", ["海", "山"])
QuickPoll.vote("lunch", "花子", "寿司")
QuickPoll.vote("trip", "太郎", "山")

again = QuickPoll.open("trip", "旅行", ["海", "山"])
IO.inspect(again, label: "同じidで開く")
IO.inspect(QuickPoll.vote("party", "花子", "鍋"), label: "無い投票")

# 昼食だけを、上限を超えるまで落とす
for _ <- 1..4 do
  with {:ok, pid} <- QuickPoll.find("lunch") do
    Process.exit(pid, :kill)
    Process.sleep(50)
  end
end

IO.inspect(QuickPoll.results("lunch"), label: "昼食")
IO.inspect(QuickPoll.results("trip"), label: "旅行")
