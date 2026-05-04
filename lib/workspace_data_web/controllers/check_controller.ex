defmodule WorkspaceDataWeb.CheckController do
  use WorkspaceDataWeb, :controller

  alias WorkspaceData.Checks
  alias WorkspaceData.Checks.Runner

  def index(conn, _params) do
    checks = Checks.list_checks()
    json(conn, %{data: Enum.map(checks, &check_json/1)})
  end

  def summary(conn, _params) do
    results = Checks.latest_runs_summary()
    json(conn, %{data: results})
  end

  def history(conn, %{"check_id" => check_id} = params) do
    firm_id = params["firm_id"]
    history = Checks.check_run_history(check_id, firm_id)
    json(conn, %{data: history})
  end

  def run_all(conn, _params) do
    Runner.enqueue_all()
    json(conn, %{ok: true, message: "Check runs enqueued"})
  end

  def run_check(conn, %{"check_id" => check_id} = params) do
    firm_id = params["firm_id"]

    Runner.new(%{"check_id" => check_id, "firm_id" => firm_id})
    |> Oban.insert()

    json(conn, %{ok: true, message: "Check run enqueued"})
  end

  defp check_json(check) do
    %{
      id: check.id,
      slug: check.slug,
      name: check.name,
      description: check.description,
      category: check.category,
      severity: check.severity,
      firm_scope: check.firm_scope,
      enabled: check.enabled
    }
  end
end
