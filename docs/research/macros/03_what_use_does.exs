# use GenServer は、何を書き加えているのか（16章）
defmodule WithUse do
  use GenServer, restart: :transient

  @impl true
  def init(state), do: {:ok, state}
end

defmodule WithoutUse do
  @behaviour GenServer

  @impl true
  def init(state), do: {:ok, state}
end

functions = fn module ->
  module.__info__(:functions)
  |> Enum.map_join("、", fn {name, arity} -> "#{name}/#{arity}" end)
end

IO.puts("use あり: #{functions.(WithUse)}")
IO.puts("use なし: #{functions.(WithoutUse)}")
IO.inspect(WithUse.child_spec(:arg), label: "加わった child_spec")

# use は、相手の __using__ マクロを呼ぶだけ
code = quote(do: use(GenServer, restart: :transient))

IO.puts(
  "\nuse の正体\n#{Macro.to_string(Macro.expand_once(code, __ENV__))}"
)

# use がなくても、動くGenServerは書ける
{:ok, pid} = GenServer.start(WithoutUse, 0)
IO.inspect(:sys.get_state(pid), label: "\nuse なしの状態")
