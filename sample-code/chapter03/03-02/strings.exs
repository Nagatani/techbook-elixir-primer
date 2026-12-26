title = "投票"
IO.puts("#{title}の文字数: #{String.length(title)}")
IO.puts("#{title}のバイト数: #{byte_size(title)}")
IO.puts("つなげる: " <> title <> "を開始")

# 整数のリストが、文字として表示されることがある
IO.inspect([72, 105])
IO.inspect([72, 105] == ~c"Hi", label: "同じ値か")
IO.inspect([72, 105], charlists: :as_lists)
