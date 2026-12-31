defmodule Line do
  def new, do: :queue.new()
  # :queue.in/2 は、要素が先、待ち行列が後
  def join(line, name), do: :queue.in(name, line)

  def next(line) do
    case :queue.out(line) do
      {{:value, first}, rest} -> {first, rest}
      {:empty, _line} -> :empty
    end
  end
end

line = Line.new() |> Line.join("花子") |> Line.join("太郎")
{first, line} = Line.next(line)
IO.puts(first)
{second, line} = Line.next(line)
IO.puts(second)
IO.inspect(Line.next(line))
