defmodule Settings do
  # 環境変数は、いつも文字列で届く。既定の値も文字列にそろえて、最後に変える
  def port, do: "PORT" |> System.get_env("4000") |> String.to_integer()
end

IO.inspect(Settings.port() + 1, label: "決めないとき")

System.put_env("PORT", "5000")

try do
  IO.inspect(Settings.port() + 1, label: "5000にしたとき")
rescue
  e -> IO.puts("失敗: #{Exception.message(e)}")
end
