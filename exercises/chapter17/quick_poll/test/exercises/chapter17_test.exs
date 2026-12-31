defmodule QuickPollWeb.Chapter17Test do
  use QuickPollWeb.ConnCase, async: false
  import QuickPoll.PollHelpers

  setup do
    stop_polls_on_exit()
  end

  @tag :task3
  test "JSONに、票の合計が入る", %{conn: conn} do
    id = create_poll()
    :ok = QuickPoll.vote(id, "花子", "寿司")
    :ok = QuickPoll.vote(id, "太郎", "カレー")

    body = conn |> get(~p"/api/polls/#{id}") |> json_response(200)
    assert body["total"] == 2
  end

  @tag :task4
  test "処理にかかった時間が、ヘッダーに入る", %{conn: conn} do
    assert [time] =
             conn |> get(~p"/") |> get_resp_header("x-response-time")

    assert time =~ ~r/^\d+us$/
  end
end
