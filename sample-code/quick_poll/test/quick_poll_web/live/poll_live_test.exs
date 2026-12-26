defmodule QuickPollWeb.PollLiveTest do
  use QuickPollWeb.ConnCase, async: false
  import Phoenix.LiveViewTest
  import QuickPoll.PollHelpers

  @moduletag :capture_log

  setup do
    stop_polls_on_exit()
  end

  defp vote(view, option),
    do: view |> element("#results button", option) |> render_click()

  defp votes(view, option),
    do: view |> element("#option-#{option} [data-votes]") |> render()

  test "入力中にエラーを示し、正しければ作成して移動する", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/polls/new")

    html =
      view
      |> form("#poll-form", poll: %{title: "昼食", options_text: "カレー"})
      |> render_change()

    assert html =~ "2つ以上必要です"

    view
    |> form("#poll-form", poll: %{title: "昼食", options_text: "カレー\n寿司"})
    |> render_submit()

    {path, _flash} = assert_redirect(view)
    assert path =~ "/polls/"
  end

  test "1人の票が、開いている全員の画面に届く" do
    id = create_poll()

    # build_conn/0 ごとにセッションが別なので、別の人として扱われる
    {:ok, hanako, _} = live(build_conn(), ~p"/polls/#{id}")
    {:ok, taro, _} = live(build_conn(), ~p"/polls/#{id}")

    vote(hanako, "寿司")
    assert votes(taro, "寿司") =~ "1"
    refute render(taro) =~ "あなたの票"

    vote(taro, "寿司")
    assert votes(hanako, "寿司") =~ "2"
    assert render(taro) =~ "あなたの票"
  end

  test "締め切ると、全員のボタンが押せなくなる", %{conn: conn} do
    id = create_poll()
    {:ok, view, _} = live(conn, ~p"/polls/#{id}")
    :ok = QuickPoll.close(id)
    assert has_element?(view, "#results button[disabled]", "寿司")
  end

  test "投票のプロセスが落ちても、画面はそのまま使える", %{conn: conn} do
    id = create_poll()
    {:ok, view, _} = live(conn, ~p"/polls/#{id}")
    vote(view, "カレー")

    {:ok, server} = QuickPoll.ensure_started(id)
    ref = Process.monitor(server)
    Process.exit(server, :kill)
    assert_receive {:DOWN, ^ref, _, _, _}

    vote(view, "寿司")
    assert votes(view, "カレー") =~ "0"
    assert votes(view, "寿司") =~ "1"
  end

  test "無い投票では、一覧に戻る", %{conn: conn} do
    assert {:error, {:redirect, %{to: "/"}}} =
             live(conn, ~p"/polls/#{Ecto.UUID.generate()}")
  end
end
