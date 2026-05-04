defmodule WorkspaceData.Incidents.Incident do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "incidents" do
    field :external_ref, :string
    field :title, :string
    field :description, :string
    field :severity, :string, default: "medium"
    field :status, :string, default: "open"
    field :category, :string
    field :affected_firms, {:array, :string}, default: []
    field :assignee, :string
    field :opened_at, :utc_datetime
    field :resolved_at, :utc_datetime
    field :resolution_notes, :string

    belongs_to :check, WorkspaceData.Checks.GovernanceCheck

    timestamps(type: :utc_datetime)
  end

  def changeset(incident, attrs) do
    incident
    |> cast(attrs, [:external_ref, :title, :description, :severity, :status,
                    :category, :affected_firms, :check_id, :assignee,
                    :opened_at, :resolved_at, :resolution_notes])
    |> validate_required([:title, :severity, :status, :opened_at])
    |> validate_inclusion(:severity, ~w(critical high medium low))
    |> validate_inclusion(:status, ~w(open investigating resolved closed))
    |> maybe_set_resolved_at()
  end

  defp maybe_set_resolved_at(changeset) do
    case get_change(changeset, :status) do
      s when s in ["resolved", "closed"] ->
        if get_field(changeset, :resolved_at) do
          changeset
        else
          put_change(changeset, :resolved_at, DateTime.utc_now() |> DateTime.truncate(:second))
        end
      _ -> changeset
    end
  end
end
