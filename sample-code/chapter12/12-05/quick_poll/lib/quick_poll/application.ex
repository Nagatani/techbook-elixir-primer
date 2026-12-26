defmodule QuickPoll.Application do
  @moduledoc false
  use Application

  @impl true
  def start(_type, _args) do
    # Registryを先に起動する。落ちたら、投票も作り直す
    children = [
      {Registry, keys: :unique, name: QuickPoll.Registry},
      QuickPoll.PollSupervisor
    ]

    opts = [strategy: :rest_for_one, name: QuickPoll.Supervisor]
    Supervisor.start_link(children, opts)
  end
end
