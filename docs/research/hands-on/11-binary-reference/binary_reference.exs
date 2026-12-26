defmodule Holder do
  # 1MBのバイナリの一部だけを覚えるプロセスを100個作る
  def start_all(keep) do
    for _ <- 1..100 do
      spawn(fn ->
        big = :binary.copy("x", 1_000_000)
        small = keep.(big)
        # 使い終わった値を片付けてから待つ
        :erlang.garbage_collect()
        wait(small)
      end)
    end
  end

  defp wait(small) do
    receive do
      :show -> IO.puts(small)
    end
  end
end

measure = fn label, keep ->
  before = :erlang.memory(:binary)
  pids = Holder.start_all(keep)
  Process.sleep(500)
  used = :erlang.memory(:binary) - before
  IO.puts("#{label}: #{div(used, 1000)}KB")
  Enum.each(pids, &Process.exit(&1, :kill))
  Process.sleep(200)
end

measure.("64バイトを切り出す", fn big ->
  binary_part(big, 0, 64)
end)

measure.("65バイトを切り出す", fn big ->
  binary_part(big, 0, 65)
end)

measure.("65バイトをコピーする", fn big ->
  big |> binary_part(0, 65) |> :binary.copy()
end)
