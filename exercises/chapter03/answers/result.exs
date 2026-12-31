show = fn result ->
  case result do
    {:ok, []} -> "見つかったが、空だった"
    {:ok, [first | _]} -> "先頭は#{first}"
    {:error, :not_found} -> "見つからない"
    {:error, reason} -> "失敗: #{reason}"
  end
end

IO.puts(show.({:ok, ["カレー", "寿司"]}))
IO.puts(show.({:ok, []}))
IO.puts(show.({:error, :not_found}))
IO.puts(show.({:error, :timeout}))
