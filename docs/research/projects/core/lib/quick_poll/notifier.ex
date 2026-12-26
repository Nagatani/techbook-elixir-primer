defmodule QuickPoll.Notifier do
  @moduledoc """
  締め切った結果を、外へ知らせる約束。

  `{モジュール, 引数}`の組で渡す。引数には、宛先など実装ごとの値を入れる。
  """

  @callback closed(QuickPoll.Poll.t(), arg :: term()) :: :ok
end
