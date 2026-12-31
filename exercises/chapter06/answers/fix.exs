defmodule Poll do
  defstruct [:title, status: :open]

  def new(title), do: %Poll{title: title}

  # この書き方なら、項目名を打ち間違えたときに KeyError で気づける
  def close(%Poll{} = poll), do: %{poll | status: :closed}
end

poll = "昼食" |> Poll.new() |> Poll.close()
IO.inspect(poll.status)

# 日付としての大小で比べる
dates = [~D[2026-02-01], ~D[2026-01-31]]
IO.inspect(Enum.max(dates, Date))
