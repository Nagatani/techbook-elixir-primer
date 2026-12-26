defmodule Bank do
  use GenServer

  def start_link(state),
    do: GenServer.start_link(__MODULE__, state, name: __MODULE__)

  def balances, do: GenServer.call(__MODULE__, :balances)

  def transfer(amount, broken?),
    do: GenServer.call(__MODULE__, {:transfer, amount, broken?})

  @impl true
  def init(state), do: {:ok, state}

  @impl true
  def handle_call(:balances, _from, state), do: {:reply, state, state}

  def handle_call({:transfer, amount, broken?}, _from, state) do
    state = %{state | a: state.a - amount}
    if broken?, do: raise("送金の途中で失敗")
    state = %{state | b: state.b + amount}
    {:reply, :ok, state}
  end
end

{:ok, _} =
  Supervisor.start_link([{Bank, %{a: 1000, b: 0}}],
    strategy: :one_for_one
  )

:ok = Bank.transfer(100, false)
IO.inspect(Bank.balances(), label: "成功した送金のあと")
old_pid = Process.whereis(Bank)

# サーバーが落ちると、返事を待っていた側にも終了が伝わる
try do
  Bank.transfer(300, true)
catch
  :exit, _reason -> IO.puts("呼び出し側: 失敗に気付いた")
end

Process.sleep(100)
IO.puts("別のプロセスになった: #{Process.whereis(Bank) != old_pid}")
IO.inspect(Bank.balances(), label: "再起動のあと")
