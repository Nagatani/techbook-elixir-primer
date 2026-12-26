defmodule QuickPollWeb.VoterId do
  @moduledoc """
  ブラウザーごとに、投票者のidをセッションに入れるPlug。

  ログインの代わりの簡単な方法で、別のブラウザーを使えばもう一度投票できる。
  """
  @behaviour Plug
  import Plug.Conn

  @impl true
  def init(opts), do: opts

  @impl true
  def call(conn, _opts) do
    if get_session(conn, :voter_id) do
      conn
    else
      put_session(conn, :voter_id, Ecto.UUID.generate())
    end
  end
end
