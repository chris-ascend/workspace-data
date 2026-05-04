import Config

config :workspace_data, WorkspaceData.Repo,
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  database: "workspace_data_dev",
  stacktrace: true,
  show_sensitive_data_on_connection_error: true,
  pool_size: 10

config :workspace_data, WorkspaceDataWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4010],
  check_origin: false,
  code_reloader: true,
  debug_errors: true,
  secret_key_base: "VWjeGPPje3EN8ZQ70PJqAd6YZTb4Ea2A797mNlovpCCiSeCly7tG6RK3iVKf0btZ",
  watchers: []

config :workspace_data, dev_routes: true

config :logger, :default_formatter, format: "[$level] $message\n"

config :phoenix, :stacktrace_depth, 20
config :phoenix, :plug_init_mode, :runtime

# Oban — run queues in dev
config :workspace_data, Oban,
  repo: WorkspaceData.Repo,
  plugins: [Oban.Plugins.Pruner],
  queues: [checks: 5]
