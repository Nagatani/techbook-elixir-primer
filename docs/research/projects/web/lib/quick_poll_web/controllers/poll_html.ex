defmodule QuickPollWeb.PollHTML do
  use QuickPollWeb, :html

  embed_templates "poll_html/*"

  attr :status, :atom, required: true

  def status(assigns) do
    ~H"""
    <span class="badge">{if @status == :open, do: "受付中", else: "締切"}</span>
    """
  end
end
