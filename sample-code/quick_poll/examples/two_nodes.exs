# QuickPollを2つのノードで動かし、票の見え方を確かめる（第20章）
#
#   MIX_ENV=test mix run --no-start examples/two_nodes.exs
#   MIX_ENV=test mix run --no-start examples/two_nodes.exs global
#
# どちらのノードも、同じデータベースのファイルを使う。
Code.require_file("../../chapter20/cluster.exs", __DIR__)
Logger.configure(level: :none)

path =
  Path.join(System.tmp_dir!(), "quick_poll_two_nodes_#{System.pid()}.db")

Cluster.start("a")
{_peer, b} = Cluster.start_peer("b")

settings = [
  {:logger, :level, :none},
  {:phoenix, :json_library, Jason},
  {:quick_poll, :placement,
   if(System.argv() == ["global"], do: :global, else: :local)},
  {:quick_poll, :ecto_repos, [QuickPoll.Repo]},
  {:quick_poll, QuickPoll.Repo, [database: path, pool_size: 1]},
  {:quick_poll, QuickPollWeb.Endpoint,
   Application.get_env(:quick_poll, QuickPollWeb.Endpoint)}
]

# aが先に起動し、表を作る。bは同じファイルを開く
for node <- [node(), b] do
  for {app, key, value} <- settings do
    :erpc.call(node, Application, :put_env, [app, key, value])
  end

  {:ok, _} =
    :erpc.call(node, Application, :ensure_all_started, [:quick_poll])

  if node == node() do
    migrations = Application.app_dir(:quick_poll, "priv/repo/migrations")

    Ecto.Migrator.run(QuickPoll.Repo, migrations, :up,
      all: true,
      log: false
    )
  end
end

on_b = fn fun, args -> :erpc.call(b, QuickPoll, fun, args) end

# ノードをまたぐ配信の準備が、整うまで待つ
Phoenix.PubSub.subscribe(QuickPoll.PubSub, "ready")

wait = fn wait ->
  :erpc.call(b, Phoenix.PubSub, :broadcast, [
    QuickPoll.PubSub,
    "ready",
    :ready
  ])

  receive do
    :ready -> :ok
  after
    50 -> wait.(wait)
  end
end

wait.(wait)

{:ok, %{id: id}} =
  QuickPoll.create(%{title: "昼食", options_text: "カレー\n寿司"})

# 両方のノードに、この投票を受け持つプロセスができる
{:ok, _} = QuickPoll.get(id)
{:ok, _} = on_b.(:get, [id])
:ok = QuickPoll.subscribe(id)

receive_votes = fn ->
  receive do
    {:poll_updated, poll} -> poll.votes
  after
    1000 -> :nothing
  end
end

:ok = on_b.(:vote, [id, "花子", "寿司"])
IO.inspect(receive_votes.(), label: "bで投票。aに届いた知らせ")

{:ok, poll} = QuickPoll.get(id)
IO.inspect(poll.votes, label: "aのプロセスが持つ写し")

{:ok, poll} = QuickPoll.Store.load(id)
IO.inspect(poll.votes, label: "データベース")

:ok = QuickPoll.vote(id, "太郎", "カレー")
IO.inspect(receive_votes.(), label: "aで投票。全員に届いた知らせ")

for suffix <- ["", "-wal", "-shm"], do: File.rm(path <> suffix)
