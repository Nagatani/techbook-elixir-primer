defmodule Poll do
  @enforce_keys [:title, :options]
  defstruct [:title, :options, status: :open, votes: %{}]
end

defmodule Demo do
  def run do
    poll = %Poll{title: "昼食", options: ["カレー", "寿司"]}
    IO.inspect(poll)
    IO.puts("構造体か: #{is_struct(poll, Poll)}")

    # 正体は、型の名前を持ったマップ
    IO.inspect(poll.__struct__, label: "__struct__")

    # 元の値は変わらない
    closed = %{poll | status: :closed}
    IO.puts("#{poll.status} → #{closed.status}")
  end
end

Demo.run()
