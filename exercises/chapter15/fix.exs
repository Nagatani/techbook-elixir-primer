# 課題2: 警告が2つ出る。警告が消え、見本と同じ出力になるように直す

defmodule Votes do
  def label(count) when is_integer(count), do: "#{count}票"

  def from_form(params), do: label("0" <> params["count"])

  def rank(count) when is_integer(count), do: "参加中"
  def rank(0), do: "まだ票がない"
end

try do
  IO.puts(Votes.from_form(%{"count" => "12"}))
rescue
  FunctionClauseError -> IO.puts("失敗")
end

IO.puts(Votes.rank(0))
