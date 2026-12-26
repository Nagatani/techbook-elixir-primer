text = "  寿司, カレー ,寿司,, ラーメン "

nested =
  Enum.uniq(
    Enum.reject(
      Enum.map(String.split(text, ","), &String.trim/1),
      &(&1 == "")
    )
  )

piped =
  text
  |> String.split(",")
  |> Enum.map(&String.trim/1)
  |> Enum.reject(&(&1 == ""))
  |> Enum.uniq()

IO.inspect(piped)
IO.inspect(nested == piped, label: "同じ結果")
