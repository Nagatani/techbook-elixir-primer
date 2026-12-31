defmodule Import do
  @type reason :: :bad_json | :bad_shape

  # 入り口で形を確かめ、中では型のそろった値だけを扱う
  @spec votes(String.t()) :: {:ok, integer()} | {:error, reason()}
  def votes(json) do
    case JSON.decode(json) do
      {:ok, %{"votes" => n}} when is_integer(n) -> {:ok, n}
      {:ok, _other} -> {:error, :bad_shape}
      {:error, _reason} -> {:error, :bad_json}
    end
  end
end

IO.inspect(Import.votes(~s({"votes": 3})))
IO.inspect(Import.votes(~s({"votes": "3"})))
IO.inspect(Import.votes("{"))
