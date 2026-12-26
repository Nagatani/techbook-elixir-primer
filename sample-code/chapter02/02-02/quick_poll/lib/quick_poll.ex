defmodule QuickPoll do
  @moduledoc """
  みんなで選ぶための投票アプリ。
  """

  @doc """
  得票数を、画面に出す文字列にする。

  ## Examples

      iex> QuickPoll.label("寿司", 3)
      "寿司: 3票"

      iex> QuickPoll.label("カレー", 0)
      "カレー: まだ票がありません"

  """
  def label(option, 0), do: "#{option}: まだ票がありません"
  def label(option, votes), do: "#{option}: #{votes}票"
end
