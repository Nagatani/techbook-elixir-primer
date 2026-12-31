defmodule Busy do
  # メールボックスの長い順に、上位だけを返す
  def top(count) do
    Process.list()
    |> Enum.map(&describe/1)
    |> Enum.reject(&is_nil/1)
    |> Enum.sort_by(fn {_name, length} -> length end, :desc)
    |> Enum.take(count)
  end

  defp describe(pid) do
    case Process.info(pid, [:registered_name, :message_queue_len]) do
      # 調べている間に終わったプロセス
      nil -> nil
      info -> {info[:registered_name], info[:message_queue_len]}
    end
  end
end

# 受け取らないプロセスを2つ作り、違う数のメッセージを送っておく
for {name, count} <- [slow: 30, slower: 300] do
  pid = spawn(fn -> Process.sleep(:infinity) end)
  Process.register(pid, name)
  for n <- 1..count, do: send(pid, n)
end

IO.inspect(Busy.top(2))
