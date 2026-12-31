# 課題2: 間違いが2つある。エラーの表示を頼りに、1つずつ直す

defmodule Label do
  def show(option, votes) do
    size = String.lenght(option)
    "#{option}（#{size}文字）: #{vote}票"
  end
end

IO.puts(Label.show("寿司", 3))
