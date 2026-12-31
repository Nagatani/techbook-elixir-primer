json = ~s({"title": "昼食", "options": [
  {"label": "寿司", "votes": 3},
  {"label": "カレー", "votes": 1}
]})

with {:ok, %{"title" => title, "options" => options}} <-
       JSON.decode(json) do
  IO.puts(title)

  for %{"label" => label, "votes" => votes} <- options do
    IO.puts("  #{label}: #{votes}票")
  end
end
