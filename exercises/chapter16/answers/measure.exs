defmodule Measure do
  # 関数で書く場合は、処理を fn で包んで渡してもらう
  def by_function(fun) do
    {_time, result} = :timer.tc(fun)
    {"名前はわからない", result}
  end

  # マクロなら、書かれたコードそのものを表示に使える
  defmacro by_macro(code) do
    text = Macro.to_string(code)

    quote do
      {_time, result} = :timer.tc(fn -> unquote(code) end)
      {unquote(text), result}
    end
  end
end

defmodule Demo do
  require Measure

  def run do
    IO.inspect(Measure.by_function(fn -> Enum.sum(1..10) end))
    IO.inspect(Measure.by_macro(Enum.sum(1..10)))
  end
end

Demo.run()
