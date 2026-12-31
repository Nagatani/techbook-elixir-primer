# 課題3: 待ち行列をリストで持っている。Erlang の :queue で書き直す

defmodule Line do
  def new, do: []
  def join(line, name), do: line ++ [name]

  def next([]), do: :empty
  def next([first | rest]), do: {first, rest}
end

line = Line.new() |> Line.join("花子") |> Line.join("太郎")
{first, line} = Line.next(line)
IO.puts(first)
{second, line} = Line.next(line)
IO.puts(second)
IO.inspect(Line.next(line))
