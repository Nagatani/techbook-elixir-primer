defmodule QuickPoll.Store.VoteRecord do
  @moduledoc "votes表の1行。"
  use Ecto.Schema

  schema "votes" do
    field :voter, :string
    belongs_to :poll, QuickPoll.Store.PollRecord, type: :binary_id
    belongs_to :option, QuickPoll.Store.OptionRecord
    timestamps(type: :utc_datetime)
  end
end
