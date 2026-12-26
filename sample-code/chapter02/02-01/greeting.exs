defmodule Greeting do
  def hello(name), do: "こんにちは、#{name}さん"
end

IO.puts(Greeting.hello("花子"))
