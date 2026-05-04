defmodule WorkspaceData.Checks.GovernanceCheck do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "governance_checks" do
    field :slug, :string
    field :name, :string
    field :description, :string
    field :category, :string
    field :severity, :string, default: "medium"
    field :sql_query, :string
    field :firm_scope, :string, default: "per_firm"
    field :enabled, :boolean, default: true
    field :pass_threshold, :integer, default: 0

    has_many :check_runs, WorkspaceData.Checks.CheckRun, foreign_key: :check_id

    timestamps(type: :utc_datetime)
  end

  def changeset(check, attrs) do
    check
    |> cast(attrs, [:slug, :name, :description, :category, :severity, :sql_query,
                    :firm_scope, :enabled, :pass_threshold])
    |> validate_required([:slug, :name, :category, :sql_query])
    |> validate_inclusion(:severity, ~w(critical high medium low))
    |> validate_inclusion(:firm_scope, ~w(per_firm global))
    |> unique_constraint(:slug)
  end
end
