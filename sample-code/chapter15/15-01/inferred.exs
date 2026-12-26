defmodule Label do
  def votes(count) when is_integer(count), do: "#{count}票"

  # 文字列を、整数しか受け取らない関数に渡している
  def from_form, do: votes("3")

  # 上の節がすべてのリストに合うので、下の節には届かない
  def top([]), do: "まだ票がありません"
  def top(options) when is_list(options), do: hd(options)
  def top([only]), do: "全員一致で#{only}"

  # total は、整数にも文字列にもなる
  def message(count) do
    total = if count > 0, do: count, else: "なし"
    total + 1
  end
end

IO.puts(Label.votes(3))
IO.puts(Label.message(3))
