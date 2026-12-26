defmodule QuickPollWeb.PollHTML do
  use QuickPollWeb, :html

  embed_templates "poll_html/*"

  attr :status, :atom, required: true

  def status(assigns) do
    ~H"""
    <span class="badge">{label(@status)}</span>
    """
  end

  defp label(:open), do: "受付中"
  defp label(:closed), do: "締切"
end
