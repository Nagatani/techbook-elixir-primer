poll = {:ok, {"昼食", [{"花子", "寿司"}, {"太郎", "カレー"}]}}

{:ok, {title, [{voter, _option} | _rest]}} = poll
IO.puts("#{title}の最初の投票者は#{voter}")
