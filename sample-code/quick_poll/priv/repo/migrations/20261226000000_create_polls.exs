defmodule QuickPoll.Repo.Migrations.CreatePolls do
  use Ecto.Migration

  def change do
    create table(:polls, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :title, :string, null: false
      add :status, :string, null: false, default: "open"
      timestamps(type: :utc_datetime)
    end

    create table(:options) do
      add :label, :string, null: false
      add :position, :integer, null: false

      add :poll_id,
          references(:polls, type: :binary_id, on_delete: :delete_all),
          null: false
    end

    create unique_index(:options, [:poll_id, :label])

    create table(:votes) do
      add :voter, :string, null: false

      add :poll_id,
          references(:polls, type: :binary_id, on_delete: :delete_all),
          null: false

      add :option_id, references(:options, on_delete: :delete_all),
        null: false

      timestamps(type: :utc_datetime)
    end

    # 1人1票を、最後に守るのはデータベース
    create unique_index(:votes, [:poll_id, :voter])
  end
end
