defmodule Label do
  # 引数が1つの show/1 と、2つの show/2 は、別の関数
  def show(count), do: show(count, "票")
  def show(count, unit), do: "#{format(count)}#{unit}"

  # defp は、このモジュールの中からだけ呼べる
  defp format(count) when count >= 1000 do
    "#{div(count, 1000)}千"
  end

  defp format(count), do: "#{count}"
end

IO.puts(Label.show(12))
IO.puts(Label.show(3000))
IO.puts(Label.show(8, "人"))
