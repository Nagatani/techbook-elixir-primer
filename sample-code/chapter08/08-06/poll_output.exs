defmodule Formatter do
  @callback format([{String.t(), non_neg_integer()}]) :: String.t()
end

defmodule TextFormatter do
  @behaviour Formatter

  @impl true
  def format(results) do
    Enum.map_join(results, "\n", fn {o, n} -> "#{o}: #{n}票" end)
  end
end

defmodule CsvFormatter do
  @behaviour Formatter

  @impl true
  def format(results) do
    lines = Enum.map(results, fn {o, n} -> "#{o},#{n}" end)
    Enum.join(["option,votes" | lines], "\n")
  end
end

defmodule Output do
  # 省略できる指定で差し替える。普段は文字で出す
  def show(results, opts \\ []) do
    formatter = Keyword.get(opts, :formatter, TextFormatter)
    results |> formatter.format() |> IO.puts()
  end
end

results = [{"寿司", 3}, {"カレー", 1}]
Output.show(results)
Output.show(results, formatter: CsvFormatter)
