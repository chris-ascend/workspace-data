defmodule WorkspaceData.Incidents do
  import Ecto.Query
  alias WorkspaceData.Repo
  alias WorkspaceData.Incidents.Incident

  def list_incidents(opts \\ []) do
    status = Keyword.get(opts, :status)
    severity = Keyword.get(opts, :severity)

    Incident
    |> maybe_filter_status(status)
    |> maybe_filter_severity(severity)
    |> order_by([i], [
      fragment("CASE severity WHEN 'critical' THEN 1 WHEN 'high' THEN 2 WHEN 'medium' THEN 3 ELSE 4 END"),
      desc: i.opened_at
    ])
    |> Repo.all()
  end

  defp maybe_filter_status(query, nil), do: query
  defp maybe_filter_status(query, status), do: where(query, [i], i.status == ^status)

  defp maybe_filter_severity(query, nil), do: query
  defp maybe_filter_severity(query, severity), do: where(query, [i], i.severity == ^severity)

  def get_incident!(id), do: Repo.get!(Incident, id)

  def create_incident(attrs) do
    attrs = Map.put_new(attrs, "opened_at", DateTime.utc_now() |> DateTime.truncate(:second))

    %Incident{}
    |> Incident.changeset(attrs)
    |> Repo.insert()
  end

  def update_incident(%Incident{} = incident, attrs) do
    incident
    |> Incident.changeset(attrs)
    |> Repo.update()
  end

  def incident_stats do
    from(i in Incident,
      select: %{
        total: count(i.id),
        open: filter(count(i.id), i.status == "open"),
        critical: filter(count(i.id), i.severity == "critical" and i.status in ["open", "investigating"]),
        investigating: filter(count(i.id), i.status == "investigating")
      }
    )
    |> Repo.one()
  end
end
