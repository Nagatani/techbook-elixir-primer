# 検証には、データベースもプロセスも要らない
input = %{"title" => "", "options_text" => "カレー", "status" => "closed"}
changeset = QuickPoll.change(input)

IO.inspect(changeset.valid?, label: "正しいか")

for {field, {message, _}} <- Enum.reverse(changeset.errors) do
  IO.puts("#{field}#{message}")
end

changeset =
  QuickPoll.change(%{title: "昼食", options_text: "カレー\n寿司\n\nカレー"})

IO.inspect(changeset.valid?, label: "正しいか")
IO.inspect(Map.keys(changeset.changes), label: "変わる項目")

labels = Enum.map(changeset.changes.options, & &1.data.label)
IO.inspect(labels, label: "選択肢")
