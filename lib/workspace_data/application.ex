defmodule WorkspaceData.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      WorkspaceDataWeb.Telemetry,
      WorkspaceData.Repo,
      {DNSCluster, query: Application.get_env(:workspace_data, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: WorkspaceData.PubSub},
      {Oban, Application.fetch_env!(:workspace_data, Oban)},
      WorkspaceDataWeb.Endpoint
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: WorkspaceData.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    WorkspaceDataWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
