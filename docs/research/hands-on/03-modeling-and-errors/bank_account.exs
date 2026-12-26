defmodule BankAccount do
  defstruct balance: 0

  def new(balance), do: %BankAccount{balance: balance}

  def withdraw(%BankAccount{balance: balance} = account, amount) do
    if amount > balance do
      {:error, :insufficient_funds}
    else
      {:ok, %{account | balance: balance - amount}}
    end
  end
end

account = BankAccount.new(1000)
{:ok, after_withdraw} = BankAccount.withdraw(account, 300)
IO.puts("引き出し後: #{after_withdraw.balance}")
IO.puts("元の値: #{account.balance}")

case BankAccount.withdraw(after_withdraw, 5000) do
  {:ok, account} -> IO.puts("残高: #{account.balance}")
  {:error, :insufficient_funds} -> IO.puts("残高不足")
end

# 続けて引き出す。途中で失敗したら、その値がそのまま返る
result =
  with {:ok, first} <- BankAccount.withdraw(account, 600),
       {:ok, second} <- BankAccount.withdraw(first, 600) do
    {:ok, second}
  end

IO.inspect(result, label: "600円を2回")
