defmodule Poll do
  defstruct [:title, status: :open]
end

defmodule Demo do
  def run(poll) do
    # Map.put は、構造体にないキーでも足してしまう
    broken = Map.put(poll, :titel, "夕食")
    IO.inspect(Map.has_key?(broken, :titel), label: "余計なキー")
    IO.inspect(broken.title, label: "本来の題名")

    # | を使う更新なら、打ち間違いに気づける
    try do
      %{poll | titel: "夕食"}
    rescue
      e in KeyError -> IO.inspect(e.key, label: "ないキー")
    end

    # 角かっこは、構造体には使えない
    try do
      poll[:title]
    rescue
      e in UndefinedFunctionError ->
        IO.puts("呼ぼうとした関数: #{e.function}/#{e.arity}")
    end
  end
end

Demo.run(struct(Poll, title: "昼食"))
