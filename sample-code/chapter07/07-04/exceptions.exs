defmodule Settings do
  # 起動時に必ず要る値。なければ、続けても意味がない
  def fetch!(settings, key) do
    case Map.fetch(settings, key) do
      {:ok, value} -> value
      :error -> raise ArgumentError, "設定 #{key} がありません"
    end
  end
end

IO.puts(Settings.fetch!(%{port: 4000}, :port))

try do
  Settings.fetch!(%{port: 4000}, :host)
rescue
  e in ArgumentError -> IO.puts("捕まえた: #{e.message}")
after
  IO.puts("後片付け")
end
