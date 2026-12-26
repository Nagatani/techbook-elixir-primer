Code.require_file("../lib/see.exs", __DIR__)

# 手紙を処理しないプロセスを、たまった数から見つける
lazy = spawn(fn -> Process.sleep(:infinity) end)
Process.register(lazy, :lazy_worker)
for n <- 1..5000, do: send(lazy, {:job, n})

IO.puts("手紙が多い順")
See.top(:message_queue_len, 3)

IO.puts("\nメモリが多い順（バイト）")
See.top(:memory, 3)
