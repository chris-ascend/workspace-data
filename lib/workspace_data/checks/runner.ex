defmodule WorkspaceData.Checks.Runner do
  @moduledoc """
  Executes a governance check against the configured CBOR read-only DB connection.
  Falls back to demo mode when CBOR_DB_URL is not set.
  """
  use Oban.Worker, queue: :checks, max_attempts: 2

  alias WorkspaceData.{Checks, Firms}
  alias WorkspaceData.Checks.{GovernanceCheck, CheckRun}

  @impl Oban.Worker
  def perform(%Oban.Job{args: %{"check_id" => check_id, "firm_id" => firm_id}}) do
    check = Checks.get_check!(check_id)
    firm = if firm_id, do: Firms.get_firm!(firm_id), else: nil

    {:ok, run} = Checks.create_check_run(%{
      check_id: check_id,
      firm_id: firm_id,
      status: "running",
      ran_at: DateTime.utc_now() |> DateTime.truncate(:second)
    })

    result = execute_check(check, firm)
    finalize_run(run, result)

    :ok
  end

  defp execute_check(%GovernanceCheck{sql_query: sql, firm_scope: scope}, firm) do
    cbor_url = System.get_env("CBOR_DB_URL")

    if cbor_url do
      run_live_check(sql, firm, scope, cbor_url)
    else
      run_demo_check(firm)
    end
  end

  defp run_live_check(sql_template, firm, _scope, cbor_url) do
    sql = interpolate_sql(sql_template, firm)

    opts = [url: cbor_url, pool_size: 2, read_only: true]

    case Postgrex.start_link(opts) do
      {:ok, conn} ->
        result =
          case Postgrex.query(conn, sql, []) do
            {:ok, %{rows: rows}} ->
              count = List.first(List.first(rows) || [0]) || 0
              {:ok, count}
            {:error, err} ->
              {:error, Exception.message(err)}
          end

        GenServer.stop(conn)
        result

      {:error, err} ->
        {:error, "Could not connect to CBOR DB: #{Exception.message(err)}"}
    end
  end

  defp interpolate_sql(sql, nil), do: sql
  defp interpolate_sql(sql, firm) do
    String.replace(sql, ":firm_slug", "'#{firm.slug}'")
  end

  # Demo mode: returns plausible synthetic counts based on firm slug
  defp run_demo_check(firm) do
    base = if firm, do: :erlang.phash2(firm.slug, 100), else: 0
    # Most firms pass; MEA always has issues in demo
    count =
      cond do
        firm && firm.slug == "MEA" -> base + 25
        firm && firm.slug in ["LMC", "BRT"] -> rem(base, 5)
        true -> 0
      end

    {:ok, count}
  end

  defp finalize_run(%CheckRun{} = run, {:ok, count}) do
    passed = count == 0

    Checks.update_check_run(run, %{
      status: if(passed, do: "passed", else: "failed"),
      passed: passed,
      result_count: count
    })
  end

  defp finalize_run(%CheckRun{} = run, {:error, msg}) do
    Checks.update_check_run(run, %{
      status: "error",
      passed: false,
      error_message: msg
    })
  end

  # Enqueue all enabled checks for all active firms
  def enqueue_all do
    checks = Checks.list_checks()
    firms = Firms.list_firms()

    jobs =
      Enum.flat_map(checks, fn check ->
        case check.firm_scope do
          "per_firm" ->
            Enum.map(firms, fn firm ->
              %{"check_id" => check.id, "firm_id" => firm.id}
            end)
          "global" ->
            [%{"check_id" => check.id, "firm_id" => nil}]
        end
      end)

    Oban.insert_all(Enum.map(jobs, &__MODULE__.new/1))
  end
end
