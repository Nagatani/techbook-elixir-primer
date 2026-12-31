defmodule Votes do
  def label(count) when is_integer(count), do: "#{count}票"

  # 外から届いた文字列を、入り口で数に変える
  def from_form(params) do
    label(String.to_integer(params["count"]))
  end

  # 狭い条件を、先に書く
  def rank(0), do: "まだ票がない"
  def rank(count) when is_integer(count), do: "参加中"
end

try do
  IO.puts(Votes.from_form(%{"count" => "12"}))
rescue
  FunctionClauseError -> IO.puts("失敗")
end

IO.puts(Votes.rank(0))
