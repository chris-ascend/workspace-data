defmodule WorkspaceData.Firms.Firm do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "firms" do
    field :slug, :string
    field :name, :string
    field :status, :string, default: "active"
    field :onboarded_at, :utc_datetime

    timestamps(type: :utc_datetime)
  end

  def changeset(firm, attrs) do
    firm
    |> cast(attrs, [:slug, :name, :status, :onboarded_at])
    |> validate_required([:slug, :name])
    |> validate_inclusion(:status, ~w(active inactive))
    |> unique_constraint(:slug)
  end
end
