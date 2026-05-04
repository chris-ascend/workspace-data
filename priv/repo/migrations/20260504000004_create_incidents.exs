defmodule WorkspaceData.Repo.Migrations.CreateIncidents do
  use Ecto.Migration

  def change do
    create table(:incidents, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :external_ref, :string
      add :title, :string, null: false
      add :description, :text
      add :severity, :string, null: false, default: "medium"
      add :status, :string, null: false, default: "open"
      add :category, :string
      add :affected_firms, {:array, :string}, default: []
      add :check_id, references(:governance_checks, type: :binary_id, on_delete: :nilify_all)
      add :assignee, :string
      add :opened_at, :utc_datetime, null: false
      add :resolved_at, :utc_datetime
      add :resolution_notes, :text

      timestamps(type: :utc_datetime)
    end

    create index(:incidents, [:status])
    create index(:incidents, [:severity])
    create index(:incidents, [:external_ref])
    create index(:incidents, [:opened_at])
  end
end
