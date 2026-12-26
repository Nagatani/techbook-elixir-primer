defmodule Count do
  # 説明では整数を返すことになっているが、実際は文字列を返す
  @spec total([integer()]) :: integer()
  def total(votes), do: "#{Enum.sum(votes)}票"
end

IO.puts(Count.total([3, 1]))
