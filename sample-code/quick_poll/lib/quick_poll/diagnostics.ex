defmodule QuickPoll.Diagnostics do
  @moduledoc """
  動いているシステムを、外からのぞくための関数。

  リリースでは、次のように呼ぶ。

      bin/quick_poll rpc "QuickPoll.Diagnostics.print()"
  """

  def print do
    IO.puts("メモリ: #{div(:erlang.memory(:total), 1_048_576)}MB")
    IO.puts("プロセス: #{length(Process.list())}個")
    IO.puts("メッセージのたまっているプロセス")

    for info <- busiest(5) do
      IO.puts("  #{info.queue}通 #{info.name} 実行中: #{info.running}")
    end

    :ok
  end

  @doc "メッセージが多い順に、プロセスを返す。"
  def busiest(count) do
    Process.list()
    |> Enum.map(&describe/1)
    # 調べている間に終わったプロセスを除く
    |> Enum.reject(&(is_nil(&1) or &1.queue == 0))
    |> Enum.sort_by(& &1.queue, :desc)
    |> Enum.take(count)
  end

  defp describe(pid) do
    keys = [
      :message_queue_len,
      :registered_name,
      :label,
      :current_stacktrace
    ]

    with info when is_list(info) <- Process.info(pid, keys) do
      %{
        pid: pid,
        queue: info[:message_queue_len],
        name: name(pid, info),
        running: running(info[:current_stacktrace])
      }
    end
  end

  defp name(pid, info) do
    cond do
      is_atom(info[:registered_name]) and info[:registered_name] != nil ->
        inspect(info[:registered_name])

      info[:label] not in [nil, :undefined] ->
        inspect(info[:label])

      true ->
        inspect(pid)
    end
  end

  # 標準ライブラリの内側ではなく、このアプリのコードの場所を示す
  defp running(stack) do
    own =
      Enum.find(stack, fn {module, _, _, _} ->
        inspect(module) =~ ~r/^QuickPoll/
      end)

    case own || List.first(stack) do
      nil ->
        "不明"

      {module, function, arity, _} ->
        Exception.format_mfa(module, function, arity)
    end
  end
end
