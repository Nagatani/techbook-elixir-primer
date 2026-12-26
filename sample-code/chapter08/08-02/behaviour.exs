defmodule Store do
  @callback save(id :: String.t(), value :: term()) :: :ok
  @callback load(id :: String.t()) :: {:ok, term()} | :error
end

defmodule FileStore do
  @behaviour Store

  @impl true
  def save(id, value) do
    File.write!(path(id), :erlang.term_to_binary(value))
  end

  @impl true
  def load(id) do
    case File.read(path(id)) do
      {:ok, binary} -> {:ok, :erlang.binary_to_term(binary)}
      {:error, :enoent} -> :error
    end
  end

  defp path(id), do: Path.join(System.tmp_dir!(), "poll_#{id}")
end

defmodule NullStore do
  @behaviour Store

  # 何も残さない。保存の要らないテストで使う
  @impl true
  def save(_id, _value), do: :ok

  @impl true
  def load(_id), do: :error
end

# モジュール名は値なので、変数に入れて呼び出せる
for store <- [FileStore, NullStore] do
  :ok = store.save("lunch", {"寿司", 3})
  IO.inspect(store.load("lunch"), label: inspect(store))
end
