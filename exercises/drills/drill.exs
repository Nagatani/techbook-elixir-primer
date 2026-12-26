# 穴埋めドリルを作り、採点する。使い方は README.md を参照。

defmodule Drill do
  # answers/ のファイルで使うマクロ。
  # 解答は __(値) と書き、問題を作るときに ___ へ置き換える。

  defmacro __using__(opts) do
    quote do
      # _ で始まる名前は、only で明示しないと取り込まれない
      import Drill, only: [__: 1, drill: 3]
      import ExUnit.Assertions
      Module.register_attribute(__MODULE__, :drills, accumulate: true)
      @before_compile Drill
      def info, do: Map.new(unquote(opts))
    end
  end

  defmacro __before_compile__(_env) do
    quote do
      def drills, do: Enum.reverse(@drills)
    end
  end

  defmacro drill(title, note, do: body) do
    name = :"drill_#{__CALLER__.line}"

    quote do
      @drills %{
        title: unquote(title),
        note: unquote(note),
        name: unquote(name),
        line: unquote(__CALLER__.line)
      }
      def unquote(name)(), do: unquote(body)
    end
  end

  defmacro __(value), do: value

  # 空欄。パターンの中では、何にも合わない値になる
  defmacro blank do
    if __CALLER__.context do
      :空欄のままです
    else
      quote do: Drill.raise_blank()
    end
  end

  def raise_blank, do: throw(:drill_blank)
end

defmodule Drill.Source do
  @dir __DIR__

  def answers, do: Path.wildcard(Path.join(@dir, "answers/*.exs"))
  def id(path), do: path |> Path.basename() |> String.slice(0, 2)
  def work(path), do: Path.join([@dir, "work", Path.basename(path)])

  def find(number) do
    id = String.pad_leading(number, 2, "0")
    Enum.find(answers(), &(id(&1) == id))
  end

  # __(値) を ___ に置き換えて、問題の文章を作る
  def to_question(source) do
    opts = [columns: true, token_metadata: true]
    {:ok, ast} = Code.string_to_quoted(source, opts)

    {_, spots} =
      Macro.prewalk(ast, [], fn
        {:__, meta, [_]} = node, acc ->
          from = {meta[:line], meta[:column]}
          to = {meta[:closing][:line], meta[:closing][:column]}
          {node, [{from, to} | acc]}

        node, acc ->
          {node, acc}
      end)

    lines = String.split(source, "\n")

    spots
    |> Enum.sort(:desc)
    |> Enum.reduce(lines, &replace/2)
    |> Enum.join("\n")
  end

  defp replace({{l1, c1}, {l2, c2}}, lines) do
    head = lines |> Enum.at(l1 - 1) |> cut(0, c1 - 1)
    tail = lines |> Enum.at(l2 - 1) |> cut(c2, :rest)
    {before, rest} = Enum.split(lines, l1 - 1)
    before ++ [head <> "___" <> tail] ++ Enum.drop(rest, l2 - l1 + 1)
  end

  # 列の番号は、コードポイントの数で数えられている
  defp cut(line, from, :rest) do
    line |> String.to_charlist() |> Enum.drop(from) |> to_string()
  end

  defp cut(line, from, count) do
    line
    |> String.to_charlist()
    |> Enum.slice(from, count)
    |> to_string()
  end
end

defmodule Drill.Runner do
  @limit 5_000

  # 1つのファイルを読み込み、{:ok, モジュール} か {:error, 説明} を返す
  def load(source, file) do
    source = String.replace(source, ~r/\b___\b/, "Drill.blank()")

    {result, notices} =
      Code.with_diagnostics(fn ->
        try do
          [{module, _} | _] =
            source
            |> Code.compile_string(file)
            |> Enum.filter(fn {m, _} ->
              function_exported?(m, :drills, 0)
            end)

          {:ok, module}
        rescue
          e -> {:error, Exception.message(e)}
        end
      end)

    case result do
      {:ok, module} -> {:ok, module}
      {:error, text} -> {:error, compile_error(text, notices)}
    end
  end

  defp compile_error(text, notices) do
    errors =
      for %{severity: :error} = n <- notices do
        "#{line(n.position)}行目: #{n.message}"
      end

    Enum.join([text | errors], "\n")
  end

  defp line({line, _}), do: line
  defp line(line), do: line

  # 問題ごとに新しいプロセスで動かす。手紙や異常終了が、次の問題に
  # 影響しないようにするため
  def run(module, drill) do
    parent = self()
    ref = make_ref()

    {pid, monitor} =
      spawn_monitor(fn ->
        send(parent, {ref, attempt(module, drill.name)})
      end)

    receive do
      {^ref, result} ->
        Process.demonitor(monitor, [:flush])
        result

      {:DOWN, ^monitor, _, _, reason} ->
        {:error, "プロセスが落ちた: #{inspect(reason)}"}
    after
      @limit ->
        Process.demonitor(monitor, [:flush])
        Process.exit(pid, :kill)
        {:error, "#{div(@limit, 1000)}秒以内に終わらなかった"}
    end
  end

  defp attempt(module, name) do
    apply(module, name, [])
    :ok
  rescue
    e in ExUnit.AssertionError -> {:error, assertion(e)}
    e -> {:error, Exception.format_banner(:error, e, __STACKTRACE__)}
  catch
    :throw, :drill_blank -> :blank
    kind, reason -> {:error, Exception.format_banner(kind, reason)}
  end

  defp assertion(e) do
    none = ExUnit.AssertionError.no_value()

    values =
      for {label, value} <- [左: e.left, 右: e.right], value != none do
        "  #{label}: #{inspect(value)}"
      end

    Enum.join([e.message | values], "\n")
  end
end

defmodule Drill.CLI do
  alias Drill.{Runner, Source}

  def main([]), do: list()
  def main(["verify"]), do: verify()
  def main([n]), do: with_file(n, &check/1)
  def main([n, "watch"]), do: with_file(n, &watch(&1, nil))
  def main([n, "reset"]), do: with_file(n, &reset/1)
  def main([n, "answer", q]), do: with_file(n, &answer(&1, q))
  def main(_), do: usage()

  defp usage do
    IO.puts("""
    elixir drill.exs              一覧と進み具合
    elixir drill.exs 1            1番を始める、または採点する
    elixir drill.exs 1 watch      保存するたびに採点する
    elixir drill.exs 1 answer 3   1番の問3の解答と解説
    elixir drill.exs 1 reset      1番を最初からやり直す
    elixir drill.exs verify       すべての解答を検証する
    """)
  end

  defp with_file(number, fun) do
    case Source.find(number) do
      nil -> IO.puts("#{number}番はありません") && usage()
      path -> fun.(path)
    end
  end

  defp list do
    for path <- Source.answers() do
      {:ok, module} = Runner.load(File.read!(path), path)
      info = module.info()
      total = length(module.drills())
      state = progress(Source.work(path), total)
      id = Source.id(path)
      IO.puts("#{id}  #{info.title}（#{info.chapter}章）  #{state}")
    end

    IO.puts("\n始めるには: elixir drill.exs 1")
  end

  defp progress(work, total) do
    with {:ok, source} <- File.read(work),
         {:ok, module} <- Runner.load(source, work) do
      done =
        Enum.count(module.drills(), &(Runner.run(module, &1) == :ok))

      "#{done}/#{total}"
    else
      {:error, :enoent} -> "未着手 #{total}問"
      {:error, _} -> "書きかけ（構文エラー）"
    end
  end

  defp check(path) do
    work = Source.work(path)

    if not File.exists?(work) do
      write_question(path, work)
      IO.puts("問題を作りました: #{Path.relative_to_cwd(work)}")
      IO.puts("___ を書き換えて、もう一度実行してください\n")
    end

    case Runner.load(File.read!(work), work) do
      {:error, text} ->
        IO.puts("読み込めませんでした。\n#{text}")

      {:ok, module} ->
        grade(module, path, work)
    end
  end

  # 上から順に採点し、最初にできていない問題で止まる
  defp grade(module, path, work) do
    drills = Enum.with_index(module.drills(), 1)
    total = length(drills)

    stuck =
      Enum.find_value(drills, fn {drill, n} ->
        case Runner.run(module, drill) do
          :ok -> nil
          other -> {drill, n, other}
        end
      end)

    case stuck do
      nil ->
        IO.puts("#{bar(total, total)}\nすべて正解です")

      {drill, n, result} ->
        IO.puts(bar(n - 1, total))
        IO.puts("\n問#{n} #{drill.title}")
        IO.puts("#{Path.relative_to_cwd(work)}:#{drill.line}")
        IO.puts(reason(result))
        id = Source.id(path)
        IO.puts("\n解答と解説: elixir drill.exs #{id} answer #{n}")
    end
  end

  defp reason(:blank), do: "空欄（___）が残っています"
  defp reason({:error, text}), do: "まだ合っていません。\n#{text}"

  defp bar(done, total) do
    String.duplicate("#", done) <>
      String.duplicate("-", total - done) <> " #{done}/#{total}"
  end

  defp watch(path, last) do
    work = Source.work(path)
    now = File.exists?(work) && File.stat!(work).mtime

    if now == false or now != last do
      IO.puts("\n----------------------------------------")
      check(path)
    end

    Process.sleep(500)
    watch(path, File.stat!(work).mtime)
  end

  defp reset(path) do
    work = Source.work(path)

    if File.exists?(work) do
      File.rename!(work, work <> ".bak")
      IO.puts("書いた内容は #{Path.basename(work)}.bak に残しました")
    end

    check(path)
  end

  defp answer(path, q) do
    source = File.read!(path)
    {:ok, module} = Runner.load(source, path)
    drills = module.drills()

    case Integer.parse(q) do
      {n, ""} when n in 1..length(drills)//1 ->
        show_answer(source, drills, n)

      _ ->
        IO.puts("問1から問#{length(drills)}までです")
    end
  end

  defp show_answer(source, drills, n) do
    drill = Enum.at(drills, n - 1)
    lines = source |> String.split("\n") |> Enum.drop(drill.line - 1)
    size = Enum.find_index(lines, &(&1 == "  end")) + 1

    IO.puts("問#{n} #{drill.title}\n")
    IO.puts(lines |> Enum.take(size) |> Enum.join("\n"))
    IO.puts("\n#{drill.note}\n")
    IO.puts("__( ) の中が解答です")
  end

  defp write_question(path, work) do
    File.mkdir_p!(Path.dirname(work))
    File.write!(work, path |> File.read!() |> Source.to_question())
  end

  # 解答がすべて正しいことと、空欄のままでは正解にならないことを確かめる
  defp verify do
    results =
      for path <- Source.answers() do
        source = File.read!(path)
        name = Path.basename(path)
        {:ok, solved} = Runner.load(source, name)

        wrong =
          for d <- solved.drills(),
              r = Runner.run(solved, d),
              r != :ok do
            "#{name}:#{d.line} 解答が合わない: #{inspect(r)}"
          end

        {:ok, blank} = Runner.load(Source.to_question(source), name)

        loose =
          for d <- blank.drills(), Runner.run(blank, d) == :ok do
            "#{name}:#{d.line} 空欄のまま正解になる"
          end

        Enum.each(wrong ++ loose, &IO.puts(:stderr, &1))
        {length(solved.drills()), length(wrong ++ loose)}
      end

    total = results |> Enum.map(&elem(&1, 0)) |> Enum.sum()
    bad = results |> Enum.map(&elem(&1, 1)) |> Enum.sum()
    IO.puts("ドリルの検証: #{length(results)}組 #{total}問、問題 #{bad}件")
    if bad > 0, do: System.halt(1)
  end
end

Code.compiler_options(ignore_module_conflict: true)
Logger.configure(level: :none)
# assert_receive が使う設定を読み込む
Application.load(:ex_unit)
Application.put_env(:ex_unit, :assert_receive_timeout, 1_000)
Drill.CLI.main(System.argv())
