defmodule WorkspaceDataWeb.IncidentController do
  use WorkspaceDataWeb, :controller

  alias WorkspaceData.Incidents

  def index(conn, params) do
    opts = [
      status: params["status"],
      severity: params["severity"]
    ]
    incidents = Incidents.list_incidents(opts)
    stats = Incidents.incident_stats()
    json(conn, %{data: Enum.map(incidents, &incident_json/1), stats: stats})
  end

  def show(conn, %{"id" => id}) do
    incident = Incidents.get_incident!(id)
    json(conn, %{data: incident_json(incident)})
  end

  def create(conn, %{"incident" => attrs}) do
    case Incidents.create_incident(attrs) do
      {:ok, incident} ->
        conn
        |> put_status(:created)
        |> json(%{data: incident_json(incident)})

      {:error, changeset} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{errors: format_errors(changeset)})
    end
  end

  def update(conn, %{"id" => id, "incident" => attrs}) do
    incident = Incidents.get_incident!(id)

    case Incidents.update_incident(incident, attrs) do
      {:ok, updated} ->
        json(conn, %{data: incident_json(updated)})

      {:error, changeset} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{errors: format_errors(changeset)})
    end
  end

  defp incident_json(i) do
    %{
      id: i.id,
      external_ref: i.external_ref,
      title: i.title,
      description: i.description,
      severity: i.severity,
      status: i.status,
      category: i.category,
      affected_firms: i.affected_firms,
      assignee: i.assignee,
      opened_at: i.opened_at,
      resolved_at: i.resolved_at,
      resolution_notes: i.resolution_notes,
      inserted_at: i.inserted_at,
      updated_at: i.updated_at
    }
  end

  defp format_errors(changeset) do
    Ecto.Changeset.traverse_errors(changeset, fn {msg, opts} ->
      Enum.reduce(opts, msg, fn {key, value}, acc ->
        String.replace(acc, "%{#{key}}", to_string(value))
      end)
    end)
  end
end
