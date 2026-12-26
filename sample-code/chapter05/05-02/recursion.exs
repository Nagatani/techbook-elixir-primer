defmodule MyList do
  # 空のリストの合計は0
  def sum([]), do: 0
  # 先頭と、残りの合計を足す
  def sum([first | rest]), do: first + sum(rest)

  # 途中の結果を、引数に持たせる書き方
  def sum_with_acc(list), do: do_sum(list, 0)

  defp do_sum([], acc), do: acc
  defp do_sum([first | rest], acc), do: do_sum(rest, acc + first)
end

IO.puts(MyList.sum([12, 30, 7]))
IO.puts(MyList.sum_with_acc([12, 30, 7]))
