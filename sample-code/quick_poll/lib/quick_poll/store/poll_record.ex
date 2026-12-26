defmodule QuickPoll.Store.PollRecord do
  @moduledoc "polls表の1行。入力の検証も受け持つ。"
  use Ecto.Schema
  import Ecto.Changeset

  alias QuickPoll.Store.{OptionRecord, VoteRecord}

  @primary_key {:id, :binary_id, autogenerate: true}
  schema "polls" do
    field :title, :string
    field :status, Ecto.Enum, values: [:open, :closed], default: :open
    # 画面では、1行に1つずつ選択肢を書いてもらう
    field :options_text, :string, virtual: true

    has_many :options, OptionRecord,
      foreign_key: :poll_id,
      preload_order: [asc: :position]

    has_many :votes, VoteRecord, foreign_key: :poll_id
    timestamps(type: :utc_datetime)
  end

  # 入力から受け取ってよい項目
  @inputs [:title, :options_text]

  def changeset(poll, attrs) do
    poll
    |> cast(attrs, @inputs)
    |> validate_required(@inputs, message: "を入力してください")
    |> validate_length(:title, max: 50, message: "は50文字までです")
    |> validate_options()
  end

  defp validate_options(changeset) do
    labels = changeset |> get_field(:options_text) |> to_labels()

    cond do
      # 未入力のエラーは、すでに付いている
      labels == [] ->
        changeset

      length(labels) < 2 ->
        add_error(changeset, :options_text, "は2つ以上必要です")

      length(labels) > 10 ->
        add_error(changeset, :options_text, "は10個までです")

      Enum.any?(labels, &(String.length(&1) > 50)) ->
        add_error(changeset, :options_text, "は1つ50文字までです")

      true ->
        put_assoc(changeset, :options, to_options(labels))
    end
  end

  defp to_labels(nil), do: []

  defp to_labels(text) do
    text
    |> String.split("\n")
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
    |> Enum.uniq()
  end

  defp to_options(labels) do
    for {label, position} <- Enum.with_index(labels) do
      %OptionRecord{label: label, position: position}
    end
  end
end
