count = 100_000
parent = self()

{time, total} =
  :timer.tc(fn ->
    # 10万個のプロセスを起動し、それぞれが自分の番号を2倍にして送り返す
    for n <- 1..count do
      spawn(fn -> send(parent, {:result, n * 2}) end)
    end

    # 届いたメッセージを10万回受け取り、合計する
    Enum.reduce(1..count, 0, fn _, sum ->
      receive do
        {:result, value} -> sum + value
      end
    end)
  end)

IO.puts("プロセス数: #{count}")
IO.puts("合計: #{total}")
IO.puts("時間: #{div(time, 1000)}ミリ秒")
