# 課題1: 実行する前に、3つの結果を紙に書く

defprotocol Size do
  def of(value)
end

defimpl Size, for: BitString do
  def of(text), do: String.length(text)
end

defimpl Size, for: List do
  def of(list), do: length(list)
end

defmodule Report do
  def show(value), do: IO.inspect(Size.of(value))
end

Report.show("カレー")
Report.show(["カレー", "寿司"])

try do
  Report.show(%{カレー: 1})
rescue
  e -> IO.inspect(e.__struct__)
end
