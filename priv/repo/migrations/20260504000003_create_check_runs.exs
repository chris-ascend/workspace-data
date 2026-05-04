defmodule WorkspaceData.Repo.Migrations.CreateCheckRuns do
  use Ecto.Migration

  def change do
    create table(:check_runs, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :check_id, references(:governance_checks, type: :binary_id, on_delete: :delete_all), null: false
      add :firm_id, references(:firms, type: :binary_id, on_delete: :delete_all)
      add :status, :string, null: false, default: "pending"
      add :result_count, :integer
      add :passed, :boolean
      add :error_message, :text
      add :metadata, :map, default: %{}
      add :ran_at, :utc_datetime

      timestamps(type: :utc_datetime)
    end

    create index(:check_runs, [:check_id])
    create index(:check_runs, [:firm_id])
    create index(:check_runs, [:status])
    create index(:check_runs, [:ran_at])
    create index(:check_runs, [:check_id, :firm_id, :ran_at])
  end
end
