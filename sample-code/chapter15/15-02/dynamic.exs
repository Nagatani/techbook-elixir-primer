defmodule Import do
  # JSONの中身は、実行するまでわからない
  def total(json) do
    data = JSON.decode!(json)
    data["寿司"] + data["カレー"]
  end
end

IO.puts(Import.total(~s({"寿司": 3, "カレー": 1})))

try do
  Import.total(~s({"寿司": "3", "カレー": 1}))
rescue
  e in ArithmeticError -> IO.puts("失敗: #{Exception.message(e)}")
end
