defmodule QuickPollWeb.PollController do
  use QuickPollWeb, :controller

  def index(conn, _params) do
    render(conn, :index, polls: QuickPoll.list_recent())
  end

  # URLから来る値は、文字列のキーで届く
  def show(conn, %{"id" => id}) do
    case QuickPoll.get(id) do
      {:ok, poll} ->
        results =
          for {label, votes} <- QuickPoll.Poll.results(poll),
              do: %{label: label, votes: votes}

        json(conn, %{
          title: poll.title,
          status: poll.status,
          results: results
        })

      {:error, :not_found} ->
        conn |> put_status(:not_found) |> json(%{error: "not_found"})
    end
  end
end
