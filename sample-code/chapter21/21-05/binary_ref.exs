# 10MBの本文から、先頭の100バイトだけを使いたい
body = String.duplicate("a", 10_000_000)

part = binary_part(body, 0, 100)
IO.inspect(byte_size(part), label: "見かけの大きさ")
IO.inspect(:binary.referenced_byte_size(part), label: "つかんでいる大きさ")

copy = :binary.copy(part)
IO.inspect(:binary.referenced_byte_size(copy), label: "写したあと")
