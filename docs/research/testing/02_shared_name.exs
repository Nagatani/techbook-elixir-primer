# 名前を共有するテストは、同時に実行すると混ざる（14章）
#
# 2つのテストモジュールを async: true で動かし、結果を集める。
# わざと失敗させる実演なので、失敗しても終了コードは0にする。
Application.put_env(:ex_unit, :assert_receive_timeout, 1000)
ExUnit.start(autorun: false, formatters: [], seed: 0)

defmodule Shared do
  use Agent
  def start_link(_), do: Agent.start_link(fn -> 0 end, name: __MODULE__)
end

defmodule SharedTestA do
  use ExUnit.Case, async: true

  test "共有の名前で起動する" do
    start_supervised!(Shared)
    Process.sleep(50)
  end
end

defmodule SharedTestB do
  use ExUnit.Case, async: true

  test "共有の名前で起動する" do
    start_supervised!(Shared)
    Process.sleep(50)
  end
end

%{total: total, failures: failures} = ExUnit.run()
IO.puts("名前を共有: #{total}件のうち、失敗 #{failures}件")

defmodule Separate do
  use Agent
  def start_link(_), do: Agent.start_link(fn -> 0 end)
end

defmodule SeparateTestA do
  use ExUnit.Case, async: true

  test "名前を付けずに起動する" do
    start_supervised!(Separate)
    Process.sleep(50)
  end
end

defmodule SeparateTestB do
  use ExUnit.Case, async: true

  test "名前を付けずに起動する" do
    start_supervised!(Separate)
    Process.sleep(50)
  end
end

%{total: total, failures: failures} =
  ExUnit.run([SeparateTestA, SeparateTestB])

IO.puts("名前なし:   #{total}件のうち、失敗 #{failures}件")
