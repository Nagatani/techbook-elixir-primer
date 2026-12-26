dates = [~D[2026-02-01], ~D[2026-01-31]]

IO.inspect(Enum.max(dates), label: "構造としての比較")
IO.inspect(Enum.max(dates, Date), label: "日付としての比較")
IO.inspect(Date.compare(~D[2026-02-01], ~D[2026-01-31]))
