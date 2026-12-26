defmodule QuickPoll.Store.OptionRecord do
  @moduledoc "options表の1行。"
  use Ecto.Schema

  schema "options" do
    field :label, :string
    field :position, :integer
    belongs_to :poll, QuickPoll.Store.PollRecord, type: :binary_id
  end
end
