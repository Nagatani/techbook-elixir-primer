defmodule Store do
  @callback save(id :: String.t(), value :: term()) :: :ok
  @callback load(id :: String.t()) :: {:ok, term()} | :error
end

defmodule HalfStore do
  @behaviour Store

  @impl true
  def save(_id, _value), do: :ok
end

IO.puts("警告は出るが、プログラムは動く")
