defmodule QuickPoll.Application do
  @moduledoc false
  use Application

  @impl true
  def start(_type, _args) do
    children = [
      {Registry, keys: :unique, name: QuickPoll.Registry},
      {DynamicSupervisor, name: QuickPoll.PollSupervisor}
    ]

    opts = [strategy: :rest_for_one, name: QuickPoll.Supervisor]
    Supervisor.start_link(children, opts)
  end
end
