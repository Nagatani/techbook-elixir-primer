defmodule QuickPollWeb.PollControllerTest do
  use QuickPollWeb.ConnCase, async: false
  import QuickPoll.PollHelpers

  setup do
    stop_polls_on_exit()
  end

  test "一覧に、作った投票が出る", %{conn: conn} do
    create_poll("旅行")
    assert conn |> get(~p"/") |> html_response(200) =~ "旅行"
  end

  test "題名のHTMLは、そのまま実行されない", %{conn: conn} do
    create_poll("<script>alert(1)</script>")
    html = conn |> get(~p"/") |> html_response(200)
    refute html =~ "<script>alert(1)"
    assert html =~ "&lt;script&gt;alert(1)"
  end

  test "JSONで結果を返す", %{conn: conn} do
    id = create_poll()
    :ok = QuickPoll.vote(id, "花子", "寿司")

    assert conn |> get(~p"/api/polls/#{id}") |> json_response(200) == %{
             "title" => "昼食",
             "status" => "open",
             "results" => [
               %{"label" => "寿司", "votes" => 1},
               %{"label" => "カレー", "votes" => 0}
             ]
           }
  end

  test "無い投票は404", %{conn: conn} do
    assert conn |> get(~p"/api/polls/abc") |> json_response(404)
  end
end
