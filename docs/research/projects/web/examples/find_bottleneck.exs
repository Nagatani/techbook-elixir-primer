# わざと詰まらせて、原因をたどる（21章）
#
#   MIX_ENV=test mix run --no-start examples/find_bottleneck.exs
Logger.configure(level: :none)
path = Path.join(System.tmp_dir!(), "quick_poll_bottleneck_#{System.pid()}.db")
Application.put_env(:quick_poll, QuickPoll.Repo, database: path, pool_size: 5)
{:ok, _} = Application.ensure_all_started(:quick_poll)
migrations = Application.app_dir(:quick_poll, "priv/repo/migrations")
Ecto.Migrator.run(QuickPoll.Repo, migrations, :up, all: true, log: false)

{:ok, %{id: id}} = QuickPoll.create(%{title: "昼食", options_text: "カレー\n寿司"})
{:ok, %{id: other}} = QuickPoll.create(%{title: "旅行", options_text: "海\n山"})
{:ok, _} = QuickPoll.get(id)
{:ok, _} = QuickPoll.get(other)

# 投票の所要時間を、計測のイベントから集める
{:ok, times} = Agent.start_link(fn -> [] end)

collect = fn _event, %{duration: duration}, _meta, _config ->
  ms = System.convert_time_unit(duration, :native, :millisecond)
  Agent.update(times, &[ms | &1])
end

:telemetry.attach("collect", [:quick_poll, :vote, :stop], collect, nil)

vote_all = fn range ->
  Task.async_stream(range, &QuickPoll.vote(id, "user#{&1}", "寿司"),
    max_concurrency: 200,
    timeout: 10_000
  )
  |> Stream.run()
end

report = fn label ->
  sorted = times |> Agent.get_and_update(&{&1, []}) |> Enum.sort()
  middle = Enum.at(sorted, div(length(sorted), 2))
  IO.puts("#{label}: #{length(sorted)}票、中央値#{middle}ミリ秒、最大#{List.last(sorted)}ミリ秒")
end

vote_all.(1..200)
report.("普段")

# 別の接続が、書き込みの権利を1秒つかんだままにする
{:ok, blocker} = Exqlite.Sqlite3.open(path)
:ok = Exqlite.Sqlite3.execute(blocker, "BEGIN IMMEDIATE")
voting = Task.async(fn -> vote_all.(201..400) end)
Process.sleep(500)

IO.puts("\n--- 詰まっている最中 ---")
QuickPoll.Diagnostics.print()

{time, {:ok, _}} = :timer.tc(fn -> QuickPoll.get(other) end)
IO.puts("ほかの投票の表示: #{Float.round(time / 1000, 1)}ミリ秒")

Process.sleep(500)
:ok = Exqlite.Sqlite3.execute(blocker, "ROLLBACK")
Task.await(voting)
IO.puts("--- 解放したあと ---\n")
report.("詰まったとき")

{:ok, poll} = QuickPoll.get(id)
IO.puts("失われずに残った票: #{map_size(poll.votes)}")
for suffix <- ["", "-wal", "-shm"], do: File.rm(path <> suffix)
