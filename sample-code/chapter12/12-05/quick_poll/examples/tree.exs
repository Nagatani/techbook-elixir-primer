defmodule Tree do
  # 監視役に子を尋ね、段を下げながら表示する
  def print(supervisor, depth \\ 0) do
    for {id, pid, type, _} <- Supervisor.which_children(supervisor) do
      # 動的に増えた子は、idがないので種類だけを示す
      label = if id == :undefined, do: "投票ごとの監視役", else: inspect(id)
      IO.puts(String.duplicate("  ", depth) <> "#{label} [#{type}]")
      if type == :supervisor, do: print(pid, depth + 1)
    end
  end
end

QuickPoll.open("lunch", "昼食", ["カレー", "寿司"])
QuickPoll.open("trip", "旅行", ["海", "山"])

IO.puts("QuickPoll.Supervisor")
Tree.print(QuickPoll.Supervisor, 1)
