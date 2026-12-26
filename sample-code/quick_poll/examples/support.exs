defmodule Example do
  # 使い捨てのデータベースを作り、アプリケーションを起動する
  def start(name) do
    Logger.configure(level: :none)
    file = "quick_poll_#{name}_#{System.pid()}.db"
    path = Path.join(System.tmp_dir!(), file)
    config = [database: path, pool_size: 5]
    Application.put_env(:quick_poll, QuickPoll.Repo, config)
    {:ok, _} = Application.ensure_all_started(:quick_poll)

    migrations = Application.app_dir(:quick_poll, "priv/repo/migrations")
    opts = [all: true, log: false]
    Ecto.Migrator.run(QuickPoll.Repo, migrations, :up, opts)
    path
  end

  def remove(path) do
    for suffix <- ["", "-wal", "-shm"], do: File.rm(path <> suffix)
  end
end
