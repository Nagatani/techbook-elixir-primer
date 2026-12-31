polls = %{"昼食" => %{status: :open}}

case Map.fetch(polls, "夕食") do
  {:ok, poll} -> IO.inspect(Map.put(poll, :status, :closed))
  :error -> IO.puts("その投票はない")
end
