result = File.read("ない設定.txt")

# {:error, 理由} も「偽ではない値」なので、真になる
if result, do: IO.puts("if: 読めたことにされてしまう")

case result do
  {:ok, text} -> IO.puts("case: #{text}")
  {:error, reason} -> IO.puts("case: 読めない（#{reason}）")
end

# with は、合わなかった値を、加工せずにそのまま返す
port = fn settings ->
  with {:ok, text} <- Map.fetch(settings, :port),
       {number, ""} <- Integer.parse(text) do
    {:ok, number}
  end
end

IO.inspect(port.(%{port: "4000"}), label: "正しい設定")
IO.inspect(port.(%{}), label: "キーがない")
IO.inspect(port.(%{port: "40x"}), label: "数でない")
