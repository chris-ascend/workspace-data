defmodule WorkspaceData.Repo do
  use Ecto.Repo,
    otp_app: :workspace_data,
    adapter: Ecto.Adapters.Postgres
end
