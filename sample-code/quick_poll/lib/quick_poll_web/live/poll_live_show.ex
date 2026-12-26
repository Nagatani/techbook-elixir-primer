defmodule QuickPollWeb.PollLive.Show do
  use QuickPollWeb, :live_view

  alias QuickPoll.Poll

  @impl true
  def mount(%{"id" => id}, %{"voter_id" => voter}, socket) do
    # mount は2回呼ばれる。購読するのは、つながったあとだけ。
    # 読む前に購読し、その間の更新を見落とさないようにする
    if connected?(socket), do: QuickPoll.subscribe(id)

    case QuickPoll.get(id) do
      {:ok, poll} ->
        {:ok,
         socket
         |> assign(id: id, voter: voter, page_title: poll.title)
         |> assign_poll(poll)}

      {:error, :not_found} ->
        socket = put_flash(socket, :error, "投票が見つかりません")
        {:ok, redirect(socket, to: ~p"/")}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <.header>
        {@poll.title}
        <:subtitle>{@total}票</:subtitle>
        <:actions>
          <.button :if={@poll.status == :open} phx-click="close">
            締め切る
          </.button>
        </:actions>
      </.header>

      <ul id="results">
        <li :for={{option, votes} <- @results} id={"option-#{option}"}>
          <.button
            phx-click="vote"
            phx-value-option={option}
            disabled={@poll.status == :closed}
          >
            {option}
          </.button>
          <span data-votes>{votes}</span>
          <span :if={@poll.votes[@voter] == option}>あなたの票</span>
        </li>
      </ul>

      <p :if={@poll.status == :closed}>この投票は締め切りました。</p>
    </Layouts.app>
    """
  end

  @impl true
  def handle_event("vote", %{"option" => option}, socket) do
    %{id: id, voter: voter} = socket.assigns

    case QuickPoll.vote(id, voter, option) do
      # 画面は、自分の票も含めて、知らせを受け取ったときに更新する
      :ok ->
        {:noreply, socket}

      {:error, :closed} ->
        {:noreply, put_flash(socket, :error, "締め切られました")}

      {:error, :unknown_option} ->
        {:noreply, put_flash(socket, :error, "その選択肢はありません")}
    end
  end

  def handle_event("close", _params, socket) do
    :ok = QuickPoll.close(socket.assigns.id)
    {:noreply, socket}
  end

  @impl true
  def handle_info({:poll_updated, poll}, socket),
    do: {:noreply, assign_poll(socket, poll)}

  # 名前を show にすると、CoreComponents から取り込んだ関数とぶつかる
  defp assign_poll(socket, poll) do
    votes = poll |> Poll.results() |> Map.new()
    results = Enum.map(poll.options, &{&1, votes[&1]})

    assign(socket,
      poll: poll,
      results: results,
      total: map_size(poll.votes)
    )
  end
end
