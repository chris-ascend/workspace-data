defmodule WorkspaceData.Checks do
  import Ecto.Query
  alias WorkspaceData.Repo
  alias WorkspaceData.Checks.{GovernanceCheck, CheckRun}

  def list_checks do
    Repo.all(from c in GovernanceCheck, where: c.enabled == true, order_by: [c.category, c.name])
  end

  def get_check!(id), do: Repo.get!(GovernanceCheck, id)
  def get_check_by_slug!(slug), do: Repo.get_by!(GovernanceCheck, slug: slug)

  def create_check(attrs) do
    %GovernanceCheck{}
    |> GovernanceCheck.changeset(attrs)
    |> Repo.insert()
  end

  # Latest run per (check, firm) combination — uses raw SQL for NULL-safe firm_id join
  def latest_runs_summary do
    sql = """
    SELECT
      r.id          AS run_id,
      c.id          AS check_id,
      c.slug        AS check_slug,
      c.name        AS check_name,
      c.category    AS check_category,
      c.severity    AS check_severity,
      f.id          AS firm_id,
      f.slug        AS firm_slug,
      f.name        AS firm_name,
      r.status,
      r.passed,
      r.result_count,
      r.ran_at
    FROM check_runs r
    JOIN (
      SELECT check_id, firm_id, MAX(ran_at) AS max_ran_at
      FROM check_runs
      GROUP BY check_id, firm_id
    ) l ON r.check_id = l.check_id
       AND r.ran_at = l.max_ran_at
       AND (r.firm_id = l.firm_id OR (r.firm_id IS NULL AND l.firm_id IS NULL))
    JOIN governance_checks c ON c.id = r.check_id
    LEFT JOIN firms f ON f.id = r.firm_id
    ORDER BY c.category, c.name, f.name
    """

    case Repo.query(sql) do
      {:ok, %{columns: cols, rows: rows}} ->
        keys = Enum.map(cols, &String.to_atom/1)
        Enum.map(rows, fn row ->
          keys
          |> Enum.zip(row)
          |> Map.new()
        end)
      {:error, _} -> []
    end
  end

  def check_run_history(check_id, firm_id, limit \\ 30) do
    from(r in CheckRun,
      where: r.check_id == ^check_id,
      where: ^(if firm_id, do: dynamic([r], r.firm_id == ^firm_id), else: dynamic([r], is_nil(r.firm_id))),
      order_by: [desc: r.ran_at],
      limit: ^limit,
      select: %{id: r.id, status: r.status, passed: r.passed, result_count: r.result_count, ran_at: r.ran_at}
    )
    |> Repo.all()
  end

  def create_check_run(attrs) do
    %CheckRun{}
    |> CheckRun.changeset(attrs)
    |> Repo.insert()
  end

  def update_check_run(%CheckRun{} = run, attrs) do
    run
    |> CheckRun.changeset(attrs)
    |> Repo.update()
  end
end
