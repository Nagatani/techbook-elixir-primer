defmodule Greeting do
  @doc """
  挨拶を返す。

      iex> Greeting.hello("花子")
      "こんにちは、花子さん"

  """
  def hello(name), do: "こんにちは、#{name}さん"
end

IO.puts(Greeting.hello("花子"))
