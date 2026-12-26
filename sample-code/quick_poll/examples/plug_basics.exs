# Plugは、conn を受け取り、変えた conn を返す関数（第17章）
#
#   mix run --no-start examples/plug_basics.exs
# mix.exs に書いていないOTPの部品は、Mixがコードの検索先から外す。
# :httpc（HTTPクライアント）を試すあいだだけ、:inets を加える
Mix.ensure_application!(:inets)
{:ok, _} = Application.ensure_all_started([:bandit, :inets])
Logger.configure(level: :none)

defmodule Hello do
  use Plug.Builder

  # 上から順に conn が流れる
  plug :put_name
  plug :respond

  def put_name(conn, _opts) do
    conn = Plug.Conn.fetch_query_params(conn)
    assign(conn, :name, conn.query_params["name"] || "名無し")
  end

  # リクエストを受け持ったプロセスのpidも返す
  def respond(%{request_path: "/crash"}, _opts), do: raise("わざと失敗")

  def respond(conn, _opts) do
    send_resp(conn, 200, "#{conn.assigns.name}さん #{inspect(self())}")
  end
end

# サーバーがなくても、値として試せる
conn = Plug.Test.conn(:get, "/?name=hanako") |> Hello.call([])
IO.inspect({conn.status, conn.resp_body}, label: "関数として")

# 同じモジュールを、本物のサーバーで動かす。0番は、空いているポートの意味
{:ok, server} =
  Bandit.start_link(
    plug: Hello,
    port: 0,
    ip: :loopback,
    startup_log: false
  )

{:ok, {_ip, port}} = ThousandIsland.listener_info(server)

get = fn path ->
  # 接続を使い回さないようにして、1件ずつ別の接続にする
  request =
    {~c"http://127.0.0.1:#{port}#{path}", [{~c"connection", ~c"close"}]}

  {:ok, {{_, status, _}, _, body}} =
    :httpc.request(:get, request, [], body_format: :binary)

  {status, body}
end

IO.inspect(get.("/?name=taro"), label: "1件目")
IO.inspect(get.("/crash") |> elem(0), label: "失敗する依頼")
IO.inspect(get.("/?name=jiro"), label: "その次")
IO.inspect(Process.alive?(server), label: "サーバーは動いているか")
