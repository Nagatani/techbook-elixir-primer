defmodule MyMax do
  # 空のリストには最大値がないので、節を用意しない
  def max([only]), do: only

  def max([first | rest]) do
    rest_max = max(rest)
    if first > rest_max, do: first, else: rest_max
  end
end

IO.puts(MyMax.max([12, 30, 7]))
IO.puts(Enum.max([12, 30, 7]))
