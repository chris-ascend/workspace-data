defmodule WorkspaceDataWeb.FirmController do
  use WorkspaceDataWeb, :controller

  alias WorkspaceData.Firms

  def index(conn, _params) do
    firms = Firms.list_firms()
    json(conn, %{data: Enum.map(firms, &firm_json/1)})
  end

  defp firm_json(firm) do
    %{
      id: firm.id,
      slug: firm.slug,
      name: firm.name,
      status: firm.status,
      onboarded_at: firm.onboarded_at
    }
  end
end
