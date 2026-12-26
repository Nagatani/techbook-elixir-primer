defmodule QuickPollWeb.Router do
  use QuickPollWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {QuickPollWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug QuickPollWeb.VoterId
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", QuickPollWeb do
    pipe_through :browser

    # 普通のHTTPの画面（第17章）
    get "/", PollController, :index

    # つながり続ける画面（第19章）
    live "/polls/new", PollLive.New
    live "/polls/:id", PollLive.Show
  end

  scope "/api", QuickPollWeb do
    pipe_through :api

    get "/polls/:id", PollController, :show
  end

  # 開発中だけ使う観測の画面。本番で使うなら、必ずログインで守る
  if Application.compile_env(:quick_poll, :dev_routes) do
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser
      live_dashboard "/dashboard", metrics: QuickPollWeb.Telemetry
    end
  end
end
