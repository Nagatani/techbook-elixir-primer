path = Path.join(System.tmp_dir!(), "votes_#{System.pid()}.log")

lines =
  for n <- 1..200_000, do: "user#{n},#{Enum.random(["カレー", "寿司"])}\n"

File.write!(path, lines)

defmodule Memory do
  # 新しいプロセスで実行し、終わったときのメモリを返す
  def measure(fun) do
    Task.async(fn ->
      count = fun.()
      {:memory, bytes} = Process.info(self(), :memory)
      {count, div(bytes, 1024)}
    end)
    |> Task.await(:infinity)
  end
end

sushi? = &String.ends_with?(&1, "寿司")

{all, kb} =
  Memory.measure(fn ->
    path |> File.read!() |> String.split("\n") |> Enum.count(sushi?)
  end)

IO.puts("全部を読んでから数える: #{kb}KB")

{one_by_one, kb} =
  Memory.measure(fn ->
    path
    |> File.stream!()
    |> Stream.map(&String.trim/1)
    |> Enum.count(sushi?)
  end)

IO.puts("1行ずつ読みながら数える: #{kb}KB")
IO.inspect(all == one_by_one, label: "同じ結果")
File.rm!(path)
