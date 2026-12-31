# 課題3: Agent で書いたカウンターを、使う側を変えずに GenServer で書き直す。
# 終わったら、0より小さい数を足す依頼を {:error, :negative} で断る

defmodule Counter do
  use Agent

  def start_link(count), do: Agent.start_link(fn -> count end)
  def add(pid, n), do: Agent.update(pid, &(&1 + n))
  def value(pid), do: Agent.get(pid, & &1)
end

{:ok, pid} = Counter.start_link(0)
IO.inspect(Counter.add(pid, 2))
IO.inspect(Counter.add(pid, -5))
IO.inspect(Counter.value(pid))
