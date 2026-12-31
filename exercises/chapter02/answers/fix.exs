defmodule Label do
  def show(option, votes) do
    size = String.length(option)
    "#{option}（#{size}文字）: #{votes}票"
  end
end

IO.puts(Label.show("寿司", 3))
