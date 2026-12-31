# 課題1: 実行する前に、4つの結果を紙に書く

add_unit = fn count, unit -> "#{count}#{unit}" end
IO.inspect(add_unit.(3, "人"), label: "ア")

IO.inspect(Enum.map(["寿司", "カレー"], &String.length/1), label: "イ")

result =
  "3,100,200"
  |> String.split(",")
  |> Enum.map(&String.to_integer/1)
  |> Enum.reject(&(&1 < 5))

IO.inspect(result, label: "ウ")

result = "3,100,200" |> String.split(",") |> length()
IO.inspect(result, label: "エ")
