defmodule Label do
  def status(poll) do
    case Map.fetch(poll, :status) do
      {:ok, status} -> "状態: #{status}"
      nil -> "状態なし"
    end
  end
end

IO.puts(Label.status(%{status: :open}))
