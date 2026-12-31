# 課題2: 環境変数で変えたはずのポートが、数として使えない。1か所だけ直す

defmodule Settings do
  def port, do: System.get_env("PORT") || 4000
end

IO.inspect(Settings.port() + 1, label: "決めないとき")

System.put_env("PORT", "5000")

try do
  IO.inspect(Settings.port() + 1, label: "5000にしたとき")
rescue
  e -> IO.puts("失敗: #{Exception.message(e)}")
end
