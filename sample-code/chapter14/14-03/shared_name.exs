# わざと失敗させる実演なので、表示を止めて、件数だけを受け取る
ExUnit.start(autorun: false, formatters: [], seed: 0)

defmodule Counter do
  use Agent
  def start_link(opts), do: Agent.start_link(fn -> 0 end, opts)
end

defmodule Template do
  # 同じ内容のテストを、2つのモジュールに入れる
  defmacro __using__(opts) do
    quote do
      use ExUnit.Case, async: true

      test "カウンターを起動する" do
        start_supervised!({Counter, unquote(opts)})
        Process.sleep(50)
      end
    end
  end
end

defmodule SharedA, do: use(Template, name: Counter)
defmodule SharedB, do: use(Template, name: Counter)
%{failures: failures} = ExUnit.run()
IO.puts("名前を共有: 2件のうち、失敗#{failures}件")

defmodule SeparateA, do: use(Template, [])
defmodule SeparateB, do: use(Template, [])
%{failures: failures} = ExUnit.run([SeparateA, SeparateB])
IO.puts("名前なし: 2件のうち、失敗#{failures}件")
