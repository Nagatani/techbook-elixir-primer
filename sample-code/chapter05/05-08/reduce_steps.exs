votes = [12, 30, 7]

total =
  Enum.reduce(votes, 0, fn n, acc ->
    next = acc + n
    IO.puts("n=#{n}、acc=#{acc} → 次のacc=#{next}")
    # 最後の式の値が、次の回の acc になる
    next
  end)

IO.puts("結果: #{total}")

# 条件に合わない回に何を返すかを、忘れやすい
forgot = fn n, acc -> if n >= 10, do: acc + n end
IO.inspect(Enum.reduce(votes, 0, forgot), label: "elseなし")

kept = fn n, acc -> if n >= 10, do: acc + n, else: acc end
IO.inspect(Enum.reduce(votes, 0, kept), label: "elseあり")
