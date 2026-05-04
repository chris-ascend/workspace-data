defmodule WorkspaceData.Repo.Migrations.CreateGovernanceChecks do
  use Ecto.Migration

  def change do
    create table(:governance_checks, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :slug, :string, null: false
      add :name, :string, null: false
      add :description, :text
      add :category, :string, null: false
      add :severity, :string, null: false, default: "medium"
      add :sql_query, :text, null: false
      add :firm_scope, :string, null: false, default: "per_firm"
      add :enabled, :boolean, null: false, default: true
      add :pass_threshold, :integer, default: 0

      timestamps(type: :utc_datetime)
    end

    create unique_index(:governance_checks, [:slug])
    create index(:governance_checks, [:category])
    create index(:governance_checks, [:enabled])
  end
end
