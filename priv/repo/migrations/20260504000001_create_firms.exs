defmodule WorkspaceData.Repo.Migrations.CreateFirms do
  use Ecto.Migration

  def change do
    create table(:firms, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :slug, :string, null: false
      add :name, :string, null: false
      add :status, :string, null: false, default: "active"
      add :onboarded_at, :utc_datetime

      timestamps(type: :utc_datetime)
    end

    create unique_index(:firms, [:slug])
  end
end
