defmodule FizzBuzz do
  # いちばん狭い条件を、先に書く
  def say(n) when rem(n, 15) == 0, do: "FizzBuzz"
  def say(n) when rem(n, 3) == 0, do: "Fizz"
  def say(n) when rem(n, 5) == 0, do: "Buzz"
  def say(n), do: "#{n}"
end

1..15
|> Enum.map(&FizzBuzz.say/1)
|> Enum.join(" ")
|> IO.puts()
