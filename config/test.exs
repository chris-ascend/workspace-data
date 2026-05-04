import Config

config :workspace_data, WorkspaceData.Repo,
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  database: "workspace_data_test#{System.get_env("MIX_TEST_PARTITION")}",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: System.schedulers_online() * 2

config :workspace_data, WorkspaceDataWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "QAF1cYI549YW3V1irUvT6UKvGeu6gLAh4eXbx6td85uuNxg/X5fxhw/9xamUQCbI",
  server: false

config :logger, level: :warning
config :phoenix, :plug_init_mode, :runtime
config :phoenix, sort_verified_routes_query_params: true

config :workspace_data, Oban, testing: :inline
