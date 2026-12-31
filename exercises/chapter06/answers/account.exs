defmodule Account do
  @enforce_keys [:owner]
  defstruct [:owner, balance: 0, history: []]

  def new(owner), do: %Account{owner: owner}

  def deposit(%Account{} = account, amount) when amount > 0 do
    %{
      account
      | balance: account.balance + amount,
        history: [{:deposit, amount} | account.history]
    }
  end

  # 新しい順にたまるので、見せるときに並べ直す
  def history(%Account{} = account), do: Enum.reverse(account.history)
end

account =
  Account.new("花子")
  |> Account.deposit(1000)
  |> Account.deposit(500)

IO.inspect(account.balance)
IO.inspect(Account.history(account))
