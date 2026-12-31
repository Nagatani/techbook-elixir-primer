defmodule Bank do
  # 口座番号をキーにしたマップで、残高を持つ
  def new, do: %{}

  def deposit(bank, number, amount) do
    Map.update(bank, number, amount, &(&1 + amount))
  end

  def transfer(bank, from, to, amount) do
    bank |> deposit(from, -amount) |> deposit(to, amount)
  end
end

before = Bank.new() |> Bank.deposit("A", 1000) |> Bank.deposit("B", 0)
IO.inspect(Bank.transfer(before, "A", "B", 300))
IO.inspect(before)
