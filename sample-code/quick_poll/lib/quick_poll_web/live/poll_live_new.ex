defmodule QuickPollWeb.PollLive.New do
  use QuickPollWeb, :live_view

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     assign(socket,
       page_title: "投票を作る",
       form: to_form(QuickPoll.change(), as: :poll)
     )}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <.header>投票を作る</.header>
      <.form
        for={@form}
        id="poll-form"
        phx-change="validate"
        phx-submit="save"
      >
        <.input field={@form[:title]} label="題名" />
        <.input
          field={@form[:options_text]}
          type="textarea"
          label="選択肢（1行に1つ）"
          rows="5"
        />
        <.button>作る</.button>
      </.form>
    </Layouts.app>
    """
  end

  @impl true
  def handle_event("validate", %{"poll" => params}, socket) do
    changeset = QuickPoll.change(params)
    # action を付けると、入力中でもエラーを表示する
    {:noreply,
     assign(socket,
       form: to_form(changeset, as: :poll, action: :validate)
     )}
  end

  def handle_event("save", %{"poll" => params}, socket) do
    case QuickPoll.create(params) do
      {:ok, poll} ->
        {:noreply, push_navigate(socket, to: ~p"/polls/#{poll.id}")}

      {:error, changeset} ->
        {:noreply, assign(socket, form: to_form(changeset, as: :poll))}
    end
  end
end
