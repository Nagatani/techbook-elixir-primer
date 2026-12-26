defmodule Tally do
  defstruct [:option, :count]

  defimpl String.Chars do
    def to_string(tally), do: "#{tally.option}: #{tally.count}票"
  end
end

defmodule Demo do
  def run do
    tally = %Tally{option: "寿司", count: 3}
    IO.puts("結果は #{tally}")
    IO.inspect(tally)
  end
end

Demo.run()

# リストもマップも範囲も、Enumerable を実装している
IO.inspect(Enum.map(1..3, &(&1 * 10)))
IO.inspect(Enum.map(%{"寿司" => 3}, fn {k, v} -> "#{k}#{v}" end))
