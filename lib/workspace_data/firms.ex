defmodule WorkspaceData.Firms do
  import Ecto.Query
  alias WorkspaceData.Repo
  alias WorkspaceData.Firms.Firm

  def list_firms do
    Repo.all(from f in Firm, where: f.status == "active", order_by: f.name)
  end

  def get_firm!(id), do: Repo.get!(Firm, id)
  def get_firm_by_slug!(slug), do: Repo.get_by!(Firm, slug: slug)

  def create_firm(attrs) do
    %Firm{}
    |> Firm.changeset(attrs)
    |> Repo.insert()
  end
end
