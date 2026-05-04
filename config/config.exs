import Config

config :workspace_data,
  ecto_repos: [WorkspaceData.Repo],
  generators: [timestamp_type: :utc_datetime]

config :workspace_data, WorkspaceDataWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [json: WorkspaceDataWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: WorkspaceData.PubSub,
  live_view: [signing_salt: "t+FsvJib"]

config :logger, :default_formatter,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

config :phoenix, :json_library, Jason

import_config "#{config_env()}.exs"
