defmodule QuickPollWeb.Chapter19Test do
  use QuickPollWeb.ConnCase, async: true
  import Phoenix.LiveViewTest

  @tag :task2
  test "ボタンを押すたびに増える", %{conn: conn} do
    {:ok, view, _html} = live_isolated(conn, QuickPollWeb.PracticeLive)
    view |> element("#add") |> render_click()
    view |> element("#add") |> render_click()
    assert view |> element("#count") |> render() =~ "2"
  end

  @tag :task3
  test "戻すボタンで0になる", %{conn: conn} do
    {:ok, view, _html} = live_isolated(conn, QuickPollWeb.PracticeLive)
    refute has_element?(view, "#reset")
    view |> element("#add") |> render_click()
    view |> element("#reset") |> render_click()
    assert view |> element("#count") |> render() =~ "0"
    refute has_element?(view, "#reset")
  end

  @tag :task4
  test "時間がたつと減り、0で止まる", %{conn: conn} do
    session = %{"seconds" => 2, "tick" => 10}

    {:ok, view, html} =
      live_isolated(conn, QuickPollWeb.CountdownLive, session: session)

    assert html =~ "残り2秒"
    ref = Process.monitor(view.pid)
    Process.sleep(200)
    assert render(view) =~ "終了"
    refute_received {:DOWN, ^ref, _, _, _}
  end
end
