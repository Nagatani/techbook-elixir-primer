# 課題2: 合言葉がないのに、最後まで進んでしまう。1か所だけ直す
#
#   mix run --no-start examples/fix_plug.exs
defmodule Guarded do
  use Plug.Builder

  plug(:fetch_query_params)
  plug(:check_password)
  plug(:greet)

  def check_password(conn, _opts) do
    if conn.query_params["password"] == "himitsu" do
      conn
    else
      send_resp(conn, 403, "入れません")
    end
  end

  def greet(conn, _opts), do: send_resp(conn, 200, "ようこそ")
end

for path <- ["/?password=himitsu", "/"] do
  try do
    conn = Plug.Test.conn(:get, path) |> Guarded.call([])
    IO.puts("#{path} → #{conn.status} #{conn.resp_body}")
  rescue
    e -> IO.puts("#{path} → #{inspect(e.__struct__)}")
  end
end
