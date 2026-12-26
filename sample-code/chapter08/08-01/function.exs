defmodule Report do
  # 1行の書き方だけを、呼び出す側に任せる
  def render(results, format_line) do
    results |> Enum.map(format_line) |> Enum.join("\n")
  end
end

results = [{"寿司", 3}, {"カレー", 1}]

IO.puts(Report.render(results, fn {o, n} -> "#{o}: #{n}票" end))

bar = fn {o, n} -> "#{o} #{String.duplicate("*", n)}" end
IO.puts(Report.render(results, bar))
