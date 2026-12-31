# 設定ファイルから読んだ値。票の上限は10
settings = %{"limit" => 10}
votes = 50

if votes > Map.fetch!(settings, "limit") do
  IO.puts("上限を超えた")
else
  IO.puts("まだ投票できる")
end
