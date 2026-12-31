# 課題2: 間違いが2つある。直して、見本と同じ出力にする

defmodule Poll do
  defstruct [:title, status: :open]

  def new(title), do: %Poll{title: title}

  def close(%Poll{} = poll), do: Map.put(poll, :staus, :closed)
end

poll = "昼食" |> Poll.new() |> Poll.close()
IO.inspect(poll.status)

# いちばん新しい日付を選ぶ
dates = [~D[2026-02-01], ~D[2026-01-31]]
IO.inspect(Enum.max(dates))
