defmodule WorkspaceData.Checks.CheckRun do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "check_runs" do
    field :status, :string, default: "pending"
    field :result_count, :integer
    field :passed, :boolean
    field :error_message, :string
    field :metadata, :map, default: %{}
    field :ran_at, :utc_datetime

    belongs_to :check, WorkspaceData.Checks.GovernanceCheck
    belongs_to :firm, WorkspaceData.Firms.Firm

    timestamps(type: :utc_datetime)
  end

  def changeset(run, attrs) do
    run
    |> cast(attrs, [:check_id, :firm_id, :status, :result_count, :passed,
                    :error_message, :metadata, :ran_at])
    |> validate_required([:check_id, :status])
    |> validate_inclusion(:status, ~w(pending running passed failed error))
  end
end
