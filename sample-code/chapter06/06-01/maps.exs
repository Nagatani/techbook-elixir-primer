poll = %{title: "昼食", status: :open}

# 必ずあるキーは、点で読む。なければ、その場で止まる
IO.puts(poll.title)

# 角かっこで読むと、キーがなくても nil になる
IO.inspect(poll[:titel], label: "打ち間違い")
IO.inspect(Map.fetch(poll, :titel), label: "Map.fetch")
IO.inspect(Map.get(poll, :limit, 100), label: "既定の値")

# | を使う更新は、すでにあるキーだけに使える
IO.inspect(%{poll | status: :closed})
IO.inspect(Map.put(poll, :limit, 50))

# 文字列のキーとアトムのキーは、別のもの
IO.inspect(%{"title" => "夕食"}[:title], label: "種類の違うキー")
