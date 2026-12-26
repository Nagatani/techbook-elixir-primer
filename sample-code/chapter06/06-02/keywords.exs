defmodule Report do
  # 省略できる指定は、最後の引数でまとめて受け取る
  def show(title, opts \\ []) do
    mark = Keyword.get(opts, :mark, "■")
    IO.puts("#{mark} #{title}")
  end
end

Report.show("昼食")
Report.show("昼食", mark: "●")

# 正体は、{アトム, 値} のリスト
IO.inspect([mark: "●"] == [{:mark, "●"}])
