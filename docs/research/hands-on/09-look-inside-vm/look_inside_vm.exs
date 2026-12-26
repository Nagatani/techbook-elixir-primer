mb = fn bytes -> Float.round(bytes / 1_048_576, 1) end

IO.puts("OSのプロセス番号: #{System.pid()}")
IO.puts("OTP: #{System.otp_release()}")
IO.puts("動いているスケジューラー: #{System.schedulers_online()}")
IO.puts("生きているプロセス: #{length(Process.list())}")
IO.puts("プロセスの上限: #{:erlang.system_info(:process_limit)}")
IO.puts("アトムの数: #{:erlang.system_info(:atom_count)}")
IO.puts("アトムの上限: #{:erlang.system_info(:atom_limit)}")

IO.puts("メモリの内訳（MB）")

for kind <- [:total, :processes, :binary, :ets, :atom, :code] do
  IO.puts("  #{kind}: #{mb.(:erlang.memory(kind))}")
end

# 1つのプロセスの中を見る
pid = spawn(fn -> Process.sleep(:infinity) end)
keys = [:memory, :heap_size, :message_queue_len, :links]
IO.inspect(Process.info(pid, keys), label: "起動直後のプロセス")
