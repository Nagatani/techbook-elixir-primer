defmodule QuickPoll.JSONFormatter do
  @moduledoc """
  1件の記録を、1行のJSONにする。

  決まった項目だけを出す。何でも出すと、秘密の値が混ざりやすい。
  """
  @behaviour :logger_formatter

  @impl true
  def check_config(%{metadata: keys}) when is_list(keys), do: :ok

  def check_config(config),
    do: {:error, {:invalid_formatter_config, __MODULE__, config}}

  @impl true
  def format(%{level: level, msg: msg, meta: meta}, config) do
    entry = %{
      time:
        meta.time
        |> DateTime.from_unix!(:microsecond)
        |> DateTime.to_iso8601(),
      level: level,
      message: msg |> to_text(meta) |> clean()
    }

    extra =
      for key <- config.metadata,
          value = meta[key],
          into: %{},
          do: {key, clean(to_string(value))}

    [JSON.encode_to_iodata!(Map.merge(extra, entry)), "\n"]
  end

  defp to_text({:string, text}, _meta), do: text

  defp to_text({:report, report}, %{report_cb: callback})
       when is_function(callback, 1) do
    report |> callback.() |> to_text(%{})
  end

  defp to_text({:report, report}, %{report_cb: callback})
       when is_function(callback, 2) do
    callback.(report, %{single_line: true, depth: 50, chars_limit: 4096})
  end

  defp to_text({:report, report}, _meta), do: inspect(report)
  defp to_text({format, args}, _meta), do: :io_lib.format(format, args)

  # 壊れた文字が混ざっていても、記録そのものが止まらないようにする
  defp clean(text) do
    case :unicode.characters_to_binary(text) do
      binary when is_binary(binary) -> binary
      _ -> inspect(text)
    end
  end
end
