# プロセスの様子を目で見るための道具。使い方は README.md を参照。
# 学習用。本番のノードでは使わない（トレースは動作を遅くするため）。

defmodule See do
  @doc """
  関数を実行し、その間にやり取りされたメッセージを時系列で返す。

  関数の中で起動したプロセスも自動で追いかける。先に起動してある
  プロセスを含めるには、`also: [名前: pid]` を渡す。
  """
  def messages(fun, opts \\ []) do
    also = Keyword.get(opts, :also, [])
    settle = Keyword.get(opts, :settle, 50)
    # プロセス辞書に残った前回の名前を消す
    Process.delete({See, :names})

    # トレースを受け取るプロセスは、自分自身を追えない。
    # そのため、別のプロセスで関数を動かす
    {pid, monitor} =
      spawn_monitor(fn ->
        receive do
          :go -> fun.()
        end
      end)

    flags = [:send, :receive, :procs, :set_on_spawn]
    others = Keyword.values(also)
    for p <- [pid | others], do: :erlang.trace(p, true, flags)
    send(pid, :go)

    receive do
      {:DOWN, ^monitor, _, _, _} -> :ok
    end

    # 残りの処理が終わるのを少し待ってから、トレースを止める
    Process.sleep(settle)

    for p <- others, Process.alive?(p) do
      :erlang.trace(p, false, flags)
    end

    ref = :erlang.trace_delivered(:all)

    receive do
      {:trace_delivered, :all, ^ref} -> :ok
    end

    events = collect([])
    known = MapSet.new([pid | others] ++ spawned(events))
    name(pid, "main")
    for {label, p} <- also, do: name(p, to_string(label))

    events
    |> resolve_aliases()
    |> Enum.flat_map(&event(&1, known))
    |> hide_noise()
  end

  @doc "messages/2 の結果を、文章で表示する。"
  def print(events) do
    for event <- events, do: IO.puts(line(event))
    :ok
  end

  @doc "messages/2 の結果を、Mermaidのシーケンス図にする。"
  def mermaid(events) do
    people = events |> Enum.flat_map(&people/1) |> Enum.uniq()

    [
      "sequenceDiagram",
      for(p <- people, do: "  participant #{p}"),
      for(e <- events, do: "  " <> arrow(e))
    ]
    |> List.flatten()
    |> Enum.join("\n")
  end

  @doc "監視ツリーを字下げで表示する。"
  def tree(sup, depth \\ 0) do
    pad = String.duplicate("  ", depth)
    if depth == 0, do: IO.puts("#{title(sup)} [supervisor]")

    children = sup |> Supervisor.which_children() |> Enum.reverse()

    for {id, pid, type, _modules} <- children do
      IO.puts("#{pad}  #{child_name(id, pid)} [#{type}] #{inspect(pid)}")
      if type == :supervisor and is_pid(pid), do: tree(pid, depth + 1)
    end

    :ok
  end

  @doc """
  プロセスを多い順に並べる。

  `:message_queue_len`（たまった手紙）、`:memory`（バイト）、
  `:reductions`（これまでの仕事の量）を選べる。
  """
  def top(key \\ :memory, count \\ 5) do
    Process.list()
    |> Enum.map(&{&1, Process.info(&1, key)})
    |> Enum.flat_map(fn
      {pid, {^key, value}} -> [{pid, value}]
      # 調べている間に終了したプロセス
      {_pid, nil} -> []
    end)
    |> Enum.sort_by(&elem(&1, 1), :desc)
    |> Enum.take(count)
    |> Enum.each(fn {pid, value} ->
      amount = value |> to_string() |> String.pad_leading(10)
      IO.puts("#{amount}  #{title(pid)}")
    end)
  end

  # --- トレースの記録を、扱いやすい形に直す ---

  defp collect(acc) do
    receive do
      event when elem(event, 0) == :trace -> collect([event | acc])
    after
      0 -> Enum.reverse(acc)
    end
  end

  # callやTaskの返事は、pidではなく参照（エイリアス）に送られる。
  # 同じ手紙を受け取ったプロセスを探し、宛先をpidに直す
  defp resolve_aliases(events) do
    received =
      for {:trace, pid, :receive, message} <- events, into: %{} do
        {message, pid}
      end

    Enum.map(events, fn
      {:trace, from, _send, message, to} when is_reference(to) ->
        {:trace, from, :send, message, received[message]}

      event ->
        event
    end)
  end

  defp spawned(events) do
    for {:trace, _parent, :spawn, child, _mfa} <- events, do: child
  end

  defp event({:trace, from, :send, message, to}, known) do
    to = if is_atom(to), do: Process.whereis(to), else: to

    if MapSet.member?(known, to) do
      [{:message, name(from, nil), name(to, nil), text(message)}]
    else
      []
    end
  end

  # 相手がいない宛先に送った
  defp event({:trace, from, :send_to_non_existing_process, m, to}, _) do
    if is_pid(to) do
      [{:lost, name(from, nil), name(to, nil), text(m)}]
    else
      []
    end
  end

  defp event({:trace, parent, :spawn, child, _mfa}, _known) do
    [{:spawn, name(parent, nil), name(child, nil)}]
  end

  defp event({:trace, pid, :exit, reason}, _known) do
    [{:exit, name(pid, nil), reason(reason)}]
  end

  defp event(_other, _known), do: []

  # 学習の邪魔になる、内部のやり取りを除く
  defp hide_noise(events) do
    Enum.reject(events, fn
      {:message, _, _, :hidden} -> true
      {:lost, _, _, :hidden} -> true
      _ -> false
    end)
  end

  defp text({:"$gen_call", _from, request}), do: "call #{short(request)}"
  defp text({:"$gen_cast", request}), do: "cast #{short(request)}"
  defp text({:ack, _pid, _result}), do: "起動完了"

  # Taskを起動したときに渡される、内部の情報
  defp text({owner, ref, _alias, callers, {_, _, _}})
       when is_pid(owner) and is_reference(ref) and is_list(callers) do
    "仕事を渡す"
  end

  defp text({:io_request, _, _, _}), do: :hidden
  defp text({:io_reply, _, _}), do: :hidden
  defp text({:code_server, _}), do: :hidden

  defp text({[:alias | ref], reply}) when is_reference(ref) do
    "返事 #{short(reply)}"
  end

  defp text({ref, reply}) when is_reference(ref) do
    "返事 #{short(reply)}"
  end

  defp text(message), do: short(message)

  # pidや参照は毎回変わるので、短い名前に置き換える
  defp short(value) do
    value
    |> inspect(limit: 8, printable_limit: 40)
    |> String.replace(~r/#Reference<[^>]*>/, "ref")
    |> String.replace(~r/#PID<[^>]*>/, "pid")
    |> String.replace(~r/#Function<[^>]*>/, "fn")
    |> String.replace(~r/&[A-Za-z_.:]+\/\d+/, "fn")
    |> String.slice(0, 60)
  end

  defp reason({%{__struct__: module}, stack}) when is_list(stack) do
    "例外 #{inspect(module)}"
  end

  defp reason({reason, stack}) when is_list(stack), do: short(reason)
  defp reason(reason), do: short(reason)

  # --- 表示 ---

  defp line({:message, a, b, text}), do: "#{a} -> #{b}: #{text}"
  defp line({:lost, a, b, text}), do: "#{a} -> #{b}（終了済み）: #{text}"
  defp line({:spawn, a, b}), do: "#{a} が #{b} を起動"
  defp line({:exit, a, reason}), do: "#{a} が終了（#{reason}）"

  defp arrow({:message, a, b, text}), do: "#{a}-)#{b}: #{clean(text)}"
  defp arrow({:lost, a, b, text}), do: "#{a}--x#{b}: #{clean(text)}"
  defp arrow({:spawn, a, b}), do: "Note over #{a}: #{b} を起動"

  defp arrow({:exit, a, reason}) do
    "Note over #{a}: 終了（#{clean(reason)}）"
  end

  # Mermaidで特別な意味を持つ記号を置き換える
  defp clean(text) do
    text
    |> String.replace("#", "#35;")
    |> String.replace(";", "#59;")
    |> String.replace("#35#59;", "#35;")
  end

  defp people({:message, a, b, _}), do: [a, b]
  defp people({:lost, a, b, _}), do: [a, b]
  defp people({:spawn, a, b}), do: [a, b]
  defp people({:exit, a, _}), do: [a]

  # プロセスに main、P1、P2 … と順に名前を付ける
  defp name(pid, wanted) do
    names = Process.get({See, :names}, %{})

    case names do
      %{^pid => name} ->
        name

      _ ->
        number = Enum.count(names, fn {_, n} -> n != "main" end) + 1
        name = wanted || registered(pid) || "P#{number}"
        Process.put({See, :names}, Map.put(names, pid, name))
        name
    end
  end

  defp registered(pid) do
    case Process.info(pid, :registered_name) do
      {:registered_name, name} when is_atom(name) ->
        name |> inspect() |> String.replace(~r/[^A-Za-z0-9_.]/, "")

      _ ->
        nil
    end
  end

  defp child_name(id, pid) when is_pid(pid) do
    registered(pid) || inspect(id)
  end

  defp child_name(id, other), do: "#{inspect(id)}（#{other}）"

  defp title(name) when is_atom(name), do: inspect(name)

  defp title(pid) do
    label =
      registered(pid) ||
        case Process.info(pid, [:dictionary, :initial_call]) do
          nil ->
            "終了済み"

          info ->
            call(
              info[:dictionary][:"$initial_call"] || info[:initial_call]
            )
        end

    "#{label} #{inspect(pid)}"
  end

  defp call({m, f, a}), do: Exception.format_mfa(m, f, a)
end
