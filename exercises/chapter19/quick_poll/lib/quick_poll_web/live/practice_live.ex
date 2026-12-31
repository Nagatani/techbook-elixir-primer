defmodule QuickPollWeb.PracticeLive do
  @moduledoc "第19章の演習で使う、小さなカウンター。"
  use QuickPollWeb, :live_view

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, count: 0)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <p id="count">{@count}</p>
    <button id="add" phx-click="add">足す</button>
    """
  end

  @impl true
  def handle_event("add", _params, socket) do
    assign(socket, count: socket.assigns.count + 1)
    {:noreply, socket}
  end
end
