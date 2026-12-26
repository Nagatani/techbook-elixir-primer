# 暗号の部品。改ざんを見つけるための要約値を作る
hash = :crypto.hash(:sha256, "寿司")
IO.puts("要約: #{hash |> Base.encode16() |> binary_part(0, 16)}")

# 先に入れたものから取り出す、行列
queue = :queue.in("太郎", :queue.in("花子", :queue.new()))
{{:value, first}, rest} = :queue.out(queue)
IO.puts("先頭: #{first}、残り: #{:queue.len(rest)}人")

# 文字リストを求める関数には、変換して渡す
{:ok, address} = :inet.parse_address(~c"192.168.0.10")
IO.inspect(address, label: "住所")
