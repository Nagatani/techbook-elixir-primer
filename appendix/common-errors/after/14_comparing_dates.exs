today = ~D[2026-01-31]
closes_on = ~D[2026-02-01]

if Date.after?(today, closes_on) do
  IO.puts("締め切りを過ぎた")
else
  IO.puts("受付中")
end
