# Erlangのファイルをコンパイルし、Elixirから呼び出す
for file <- ["tally.erl", "basics.erl"] do
  path = __DIR__ |> Path.join(file) |> String.to_charlist()

  # :binary を付けると、.beamファイルを作らずにメモリへ読み込む
  {:ok, module, code} = :compile.file(path, [:binary, :report])
  {:module, ^module} = :code.load_binary(module, path, code)
end

{:ok, pid} = :tally.start_link()
:tally.vote(pid, "カレー")
:tally.vote(pid, "カレー")
IO.inspect(:tally.votes(pid), label: "ErlangのGenServer")

IO.inspect(:basics.classify(-3), label: "classify")
IO.inspect(:basics.sum([1, 2, 3]), label: "sum")
IO.inspect(:basics.doubled([-1, 2, 3]), label: "doubled")
IO.inspect(:basics.find(:a, %{a: 1}), label: "find")
IO.inspect(:basics.first_ok({:ok, 5}), label: "first_ok")
IO.puts(:basics.greet("花子"))

# 監視ツリーの子としても、Elixirのモジュールと同じように使える
child = %{id: :tally, start: {:tally, :start_link, []}}
{:ok, sup} = Supervisor.start_link([child], strategy: :one_for_one)
IO.inspect(Supervisor.count_children(sup).active, label: "子の数")

# よく使うErlangの標準ライブラリ
IO.inspect(:queue.to_list(:queue.in(1, :queue.new())), label: ":queue")
hash = :crypto.hash(:sha256, "vote")
IO.puts(":crypto: #{hash |> Base.encode16() |> binary_part(0, 8)}")
IO.puts(:io_lib.format("~2..0B:~2..0B", [9, 5]))
{micro, _} = :timer.tc(fn -> Enum.sum(1..1000) end)
IO.puts(":timer.tc は時間を測る: #{is_integer(micro)}")
