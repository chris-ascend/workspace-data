import Config

if System.get_env("PHX_SERVER") do
  config :workspace_data, WorkspaceDataWeb.Endpoint, server: true
end

config :workspace_data, WorkspaceDataWeb.Endpoint,
  http: [port: String.to_integer(System.get_env("PORT", "4010"))]

if config_env() == :prod do
  database_url =
    System.get_env("DATABASE_URL") ||
      raise "environment variable DATABASE_URL is missing."

  maybe_ipv6 = if System.get_env("ECTO_IPV6") in ~w(true 1), do: [:inet6], else: []

  config :workspace_data, WorkspaceData.Repo,
    url: database_url,
    pool_size: String.to_integer(System.get_env("POOL_SIZE") || "10"),
    socket_options: maybe_ipv6

  secret_key_base =
    System.get_env("SECRET_KEY_BASE") ||
      raise "environment variable SECRET_KEY_BASE is missing."

  host = System.get_env("PHX_HOST") || "localhost"

  config :workspace_data, WorkspaceDataWeb.Endpoint,
    url: [host: host, port: 443, scheme: "https"],
    http: [ip: {0, 0, 0, 0, 0, 0, 0, 0}],
    secret_key_base: secret_key_base

  config :workspace_data, Oban,
    repo: WorkspaceData.Repo,
    plugins: [Oban.Plugins.Pruner],
    queues: [checks: 10]
end
