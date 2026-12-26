defprotocol Summary do
  @doc "一覧に出す、短い説明を返す"
  def text(value)
end

defmodule Poll do
  defstruct [:title, votes: %{}]
end

defimpl Summary, for: Poll do
  def text(poll), do: "#{poll.title}（#{map_size(poll.votes)}票）"
end

# 自分で作っていない型にも、あとから加えられる
defimpl Summary, for: Date do
  def text(date), do: "#{date.month}月#{date.day}日"
end

items = [
  struct(Poll, title: "昼食", votes: %{"花子" => "寿司"}),
  ~D[2026-12-26]
]

for item <- items, do: IO.puts(Summary.text(item))

try do
  Summary.text(Enum.random([42]))
rescue
  e in Protocol.UndefinedError -> IO.puts("実装がない: #{e.value}")
end
