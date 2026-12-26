result = {:ok, %{title: "昼食", options: ["カレー", "寿司"]}}

{:ok, poll} = result
IO.puts("題名: #{poll.title}")

# 必要な場所だけに名前を付ける。_ は、値を使わないという印
{_, %{options: [first | rest]}} = result
IO.puts("先頭: #{first}")
IO.inspect(rest, label: "残り")

# 空のマップのパターンは、どのマップにも合う
%{} = %{title: "昼食"}
IO.puts("%{} は、中身のあるマップにも合う")
