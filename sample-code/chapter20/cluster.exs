defmodule Cluster do
  @moduledoc """
  1つのスクリプトの中で、2つ目のノードを起動するための道具。

  接続を受け付ける範囲を、このコンピューターの中だけに限っている。
  """
  @host "127.0.0.1"

  def start(name) do
    # epmd（ノードの名前を引く番人）も、外からの接続を受けない
    System.put_env("ERL_EPMD_ADDRESS", @host)
    {_, 0} = System.cmd("epmd", ["-daemon"])

    Application.put_env(
      :kernel,
      :inet_dist_use_interface,
      {127, 0, 0, 1}
    )

    unique = System.unique_integer([:positive])
    pid = System.pid()
    {:ok, _} = Node.start(:"#{name}_#{pid}_#{unique}@#{@host}")

    # 合言葉（cookie）は、実行のたびに作り直す
    cookie = Base.encode16(:crypto.strong_rand_bytes(16))
    Node.set_cookie(String.to_atom(cookie))
    Node.self()
  end

  def start_peer(name) do
    paths = Enum.flat_map(:code.get_path(), &[~c"-pa", &1])

    {:ok, peer, node} =
      :peer.start_link(%{
        name: :"#{name}_#{System.pid()}",
        connection: :standard_io,
        host: String.to_charlist(@host),
        args:
          [
            ~c"-setcookie",
            Atom.to_charlist(Node.get_cookie()),
            ~c"-kernel",
            ~c"inet_dist_use_interface",
            ~c"{127,0,0,1}"
          ] ++ paths
      })

    # 操作用の経路を標準入出力に分けたので、接続は自分で行う
    true = Node.connect(node)

    {:ok, _} =
      :erpc.call(node, :application, :ensure_all_started, [:elixir])

    wait_for_global(node)
    {peer, node}
  end

  # このファイルで定義したモジュールを、相手のノードにも読み込ませる
  def copy_module({:module, module, binary, _}, node) do
    {:module, ^module} =
      :erpc.call(node, :code, :load_binary, [module, ~c"copied", binary])
  end

  # 接続した直後は、:globalの名簿がまだ相手とそろっていない。
  # 目印の名前を登録し、相手からも見えるまで待つ
  def wait_for_global(node) do
    :global.re_register_name(:probe, self())

    case :erpc.call(node, :global, :whereis_name, [:probe]) do
      :undefined ->
        Process.sleep(20)
        wait_for_global(node)

      _pid ->
        :global.unregister_name(:probe)
        :ok
    end
  end

  # 番号の付いたノード名を、読みやすい名前に直す
  def short(node), do: node |> to_string() |> String.split("_") |> hd()
end
