alias WorkspaceData.{Repo, Firms, Checks, Incidents}
alias WorkspaceData.Firms.Firm
alias WorkspaceData.Checks.{GovernanceCheck, CheckRun}
alias WorkspaceData.Incidents.Incident

# ── Firms ─────────────────────────────────────────────────────────────────────
firms_data = [
  %{slug: "ODC", name: "Orcutt | Cordova"},
  %{slug: "LMC", name: "LM CPA"},
  %{slug: "PVA", name: "PVA & Associates"},
  %{slug: "MEA", name: "Meadows & Associates"},
  %{slug: "TRN", name: "Tran Group"},
  %{slug: "KPX", name: "Keppler Xact"},
  %{slug: "SLV", name: "Silverton Advisory"},
  %{slug: "BRT", name: "Bright Stone CPAs"},
]

firms =
  Enum.map(firms_data, fn attrs ->
    case Repo.get_by(Firm, slug: attrs.slug) do
      nil ->
        {:ok, firm} = Firms.create_firm(Map.put(attrs, :onboarded_at, DateTime.utc_now() |> DateTime.truncate(:second)))
        firm
      existing -> existing
    end
  end)

firm_by_slug = Map.new(firms, &{&1.slug, &1})

# ── Governance Checks ─────────────────────────────────────────────────────────
checks_data = [
  %{
    slug: "client_ident_multi_firm",
    name: "Client Multi-Firm Mapping",
    description: "Detects client_ident values mapped to multiple partner firms with _is_current=true. Root cause of CB-109.",
    category: "Pipeline Integrity",
    severity: "critical",
    firm_scope: "per_firm",
    sql_query: """
    SELECT COUNT(*) FROM (
      SELECT client_ident
      FROM databricks_clients
      WHERE _is_current = TRUE AND _is_dau_deleted = FALSE AND _partner_firm = :firm_slug
      AND client_ident IN (
        SELECT client_ident FROM databricks_clients
        WHERE _is_current = TRUE AND _is_dau_deleted = FALSE
        GROUP BY client_ident HAVING COUNT(DISTINCT _partner_firm) > 1
      )
    ) sub
    """
  },
  %{
    slug: "unscoped_records",
    name: "Unscoped Records (_partner_firm NULL)",
    description: "Records missing _partner_firm scoping — cross-firm data leak risk.",
    category: "Pipeline Integrity",
    severity: "critical",
    firm_scope: "global",
    sql_query: """
    SELECT COUNT(*) FROM contacts WHERE _partner_firm IS NULL
    """
  },
  %{
    slug: "deleted_records_active",
    name: "Soft-Deleted Records Still Active",
    description: "Records with _is_dau_deleted=true that have been updated after deletion — stale lifecycle flags.",
    category: "Pipeline Integrity",
    severity: "high",
    firm_scope: "per_firm",
    sql_query: """
    SELECT COUNT(*) FROM contacts
    WHERE _partner_firm = :firm_slug
    AND _is_dau_deleted = TRUE
    AND updated_at > deleted_at
    """
  },
  %{
    slug: "etl_failure_rate",
    name: "ETL Validation Failure Rate",
    description: "Count of records rejected during import validation in last 30 days. Threshold: 2% of imported records.",
    category: "Pipeline Integrity",
    severity: "high",
    firm_scope: "per_firm",
    sql_query: """
    SELECT COUNT(*) FROM databricks_client_addresses
    WHERE _partner_firm = :firm_slug
    AND inserted_at > NOW() - INTERVAL '30 days'
    AND validation_status != 'VALIDATED'
    """
  },
  %{
    slug: "audit_coverage_contacts",
    name: "Contacts Audit Coverage",
    description: "Percentage of contact records missing created_by_id. Values below 80% indicate an audit trail gap.",
    category: "Audit Trail",
    severity: "medium",
    firm_scope: "per_firm",
    sql_query: """
    SELECT COUNT(*) FROM contacts
    WHERE _partner_firm = :firm_slug AND created_by_id IS NULL
    """
  },
  %{
    slug: "audit_log_silence",
    name: "Audit Log Silence (7d)",
    description: "Firms with zero audit log events in the last 7 days — may indicate broken logging.",
    category: "Audit Trail",
    severity: "high",
    firm_scope: "per_firm",
    sql_query: """
    SELECT CASE WHEN COUNT(*) = 0 THEN 1 ELSE 0 END
    FROM audit_logs
    WHERE firm_slug = :firm_slug AND inserted_at > NOW() - INTERVAL '7 days'
    """
  },
  %{
    slug: "inactive_users_active",
    name: "Inactive Users Still Enabled",
    description: "Users with no login in 60+ days that are still active accounts.",
    category: "Access Control",
    severity: "medium",
    firm_scope: "per_firm",
    sql_query: """
    SELECT COUNT(*) FROM users
    WHERE partner_firm = :firm_slug AND deleted_at IS NULL
    AND (last_sign_in_at IS NULL OR last_sign_in_at < NOW() - INTERVAL '60 days')
    """
  },
  %{
    slug: "mfa_not_enabled",
    name: "Users Without MFA",
    description: "Active user accounts with MFA disabled.",
    category: "Access Control",
    severity: "high",
    firm_scope: "per_firm",
    sql_query: """
    SELECT COUNT(*) FROM users
    WHERE partner_firm = :firm_slug AND deleted_at IS NULL AND mfa_enabled = FALSE
    """
  },
  %{
    slug: "over_privileged_admins",
    name: "Over-Privileged Admin Accounts",
    description: "Admin-role users with no activity in 30+ days — privilege creep risk.",
    category: "Access Control",
    severity: "medium",
    firm_scope: "per_firm",
    sql_query: """
    SELECT COUNT(*) FROM users u
    JOIN user_roles ur ON ur.user_id = u.id
    WHERE u.partner_firm = :firm_slug AND u.deleted_at IS NULL
    AND ur.role = 'admin'
    AND (u.last_sign_in_at IS NULL OR u.last_sign_in_at < NOW() - INTERVAL '30 days')
    """
  },
  %{
    slug: "deletion_requests_sla",
    name: "Deletion Requests Near SLA Breach",
    description: "Data deletion requests open for 25+ days (SLA: 30 days).",
    category: "Compliance",
    severity: "high",
    firm_scope: "per_firm",
    sql_query: """
    SELECT COUNT(*) FROM data_deletion_requests
    WHERE firm_slug = :firm_slug AND status = 'pending'
    AND inserted_at < NOW() - INTERVAL '25 days'
    """
  },
  %{
    slug: "retention_violations",
    name: "Data Retention Policy Violations",
    description: "Records older than 7 years not yet archived per retention policy.",
    category: "Compliance",
    severity: "medium",
    firm_scope: "per_firm",
    sql_query: """
    SELECT COUNT(*) FROM contacts
    WHERE _partner_firm = :firm_slug
    AND inserted_at < NOW() - INTERVAL '7 years'
    AND archived_at IS NULL
    """
  },
]

checks =
  Enum.map(checks_data, fn attrs ->
    case Repo.get_by(GovernanceCheck, slug: attrs.slug) do
      nil ->
        {:ok, check} = Checks.create_check(attrs)
        check
      existing -> existing
    end
  end)

check_by_slug = Map.new(checks, &{&1.slug, &1})

# ── Seed demo check runs ───────────────────────────────────────────────────────
now = DateTime.utc_now() |> DateTime.truncate(:second)

demo_results = %{
  "ODC" => %{
    "client_ident_multi_firm" => {0, true},
    "deleted_records_active"  => {0, true},
    "etl_failure_rate"        => {0, true},
    "audit_coverage_contacts" => {0, true},
    "audit_log_silence"       => {0, true},
    "inactive_users_active"   => {2, false},
    "mfa_not_enabled"         => {0, true},
    "over_privileged_admins"  => {0, true},
    "deletion_requests_sla"   => {0, true},
    "retention_violations"    => {0, true},
  },
  "LMC" => %{
    "client_ident_multi_firm" => {0, true},
    "deleted_records_active"  => {0, true},
    "etl_failure_rate"        => {3, false},
    "audit_coverage_contacts" => {0, true},
    "audit_log_silence"       => {0, true},
    "inactive_users_active"   => {0, true},
    "mfa_not_enabled"         => {6, false},
    "over_privileged_admins"  => {3, false},
    "deletion_requests_sla"   => {0, true},
    "retention_violations"    => {0, true},
  },
  "PVA" => %{
    "client_ident_multi_firm" => {0, true},
    "deleted_records_active"  => {0, true},
    "etl_failure_rate"        => {84, false},
    "audit_coverage_contacts" => {142, false},
    "audit_log_silence"       => {0, true},
    "inactive_users_active"   => {0, true},
    "mfa_not_enabled"         => {0, true},
    "over_privileged_admins"  => {0, true},
    "deletion_requests_sla"   => {0, true},
    "retention_violations"    => {0, true},
  },
  "MEA" => %{
    "client_ident_multi_firm" => {30623, false},
    "deleted_records_active"  => {3, false},
    "etl_failure_rate"        => {1420, false},
    "audit_coverage_contacts" => {0, true},
    "audit_log_silence"       => {1, false},
    "inactive_users_active"   => {0, true},
    "mfa_not_enabled"         => {9, false},
    "over_privileged_admins"  => {0, true},
    "deletion_requests_sla"   => {2, false},
    "retention_violations"    => {0, true},
  },
  "TRN" => %{
    "client_ident_multi_firm" => {0, true},
    "deleted_records_active"  => {0, true},
    "etl_failure_rate"        => {0, true},
    "audit_coverage_contacts" => {0, true},
    "audit_log_silence"       => {0, true},
    "inactive_users_active"   => {1, false},
    "mfa_not_enabled"         => {0, true},
    "over_privileged_admins"  => {0, true},
    "deletion_requests_sla"   => {0, true},
    "retention_violations"    => {0, true},
  },
  "KPX" => %{
    "client_ident_multi_firm" => {0, true},
    "deleted_records_active"  => {0, true},
    "etl_failure_rate"        => {0, true},
    "audit_coverage_contacts" => {0, true},
    "audit_log_silence"       => {0, true},
    "inactive_users_active"   => {0, true},
    "mfa_not_enabled"         => {0, true},
    "over_privileged_admins"  => {0, true},
    "deletion_requests_sla"   => {0, true},
    "retention_violations"    => {0, true},
  },
  "SLV" => %{
    "client_ident_multi_firm" => {0, true},
    "deleted_records_active"  => {0, true},
    "etl_failure_rate"        => {0, true},
    "audit_coverage_contacts" => {0, true},
    "audit_log_silence"       => {0, true},
    "inactive_users_active"   => {0, true},
    "mfa_not_enabled"         => {4, false},
    "over_privileged_admins"  => {0, true},
    "deletion_requests_sla"   => {0, true},
    "retention_violations"    => {0, true},
  },
  "BRT" => %{
    "client_ident_multi_firm" => {0, true},
    "deleted_records_active"  => {0, true},
    "etl_failure_rate"        => {0, true},
    "audit_coverage_contacts" => {0, true},
    "audit_log_silence"       => {0, true},
    "inactive_users_active"   => {0, true},
    "mfa_not_enabled"         => {7, false},
    "over_privileged_admins"  => {0, true},
    "deletion_requests_sla"   => {0, true},
    "retention_violations"    => {12, false},
  },
}

Enum.each(demo_results, fn {firm_slug, check_results} ->
  firm = firm_by_slug[firm_slug]
  Enum.each(check_results, fn {check_slug, {count, passed}} ->
    check = check_by_slug[check_slug]
    if check do
      Repo.insert!(%CheckRun{
        check_id: check.id,
        firm_id: firm.id,
        status: if(passed, do: "passed", else: "failed"),
        passed: passed,
        result_count: count,
        ran_at: now,
        inserted_at: now,
        updated_at: now
      }, on_conflict: :nothing)
    end
  end)
end)

# Global checks (no firm)
global_check = check_by_slug["unscoped_records"]
if global_check do
  Repo.insert!(%CheckRun{
    check_id: global_check.id,
    firm_id: nil,
    status: "passed",
    passed: true,
    result_count: 0,
    ran_at: now,
    inserted_at: now,
    updated_at: now
  }, on_conflict: :nothing)
end

# ── Incidents ─────────────────────────────────────────────────────────────────
incidents_data = [
  %{
    external_ref: "CB-109",
    title: "BiggsKofford clients showing up under B&S and ATKG",
    description: "30,623 client_ident values mapped to multiple partner firms with _is_current=true. Root cause: on_conflict: :nothing in import workers not propagating lifecycle field updates. Fix: change conflict strategy to :replace on lifecycle fields.",
    severity: "critical",
    status: "investigating",
    category: "Pipeline Integrity",
    affected_firms: ["MEA", "LMC", "BRT"],
    assignee: "engineering",
    opened_at: ~U[2026-05-01 12:00:00Z]
  },
  %{
    external_ref: "CB-105",
    title: "Contact method addresses missing validation status",
    description: "A subset of contact_methods imported from databricks_client_addresses_immersa are missing validation_status = VALIDATED filter, causing unvalidated addresses to appear in firm views.",
    severity: "high",
    status: "open",
    category: "Pipeline Integrity",
    affected_firms: ["PVA"],
    assignee: nil,
    opened_at: ~U[2026-04-28 09:00:00Z]
  },
  %{
    external_ref: nil,
    title: "LMC: 6 users without MFA enabled",
    description: "MFA check flagged 6 active user accounts at LM CPA without multi-factor authentication. Security policy requires MFA for all users with access to tax data.",
    severity: "high",
    status: "open",
    category: "Access Control",
    affected_firms: ["LMC"],
    assignee: nil,
    opened_at: ~U[2026-05-04 10:00:00Z]
  },
  %{
    external_ref: nil,
    title: "MEA: No audit log events in 7 days",
    description: "Meadows & Associates has zero audit log events recorded in the past 7 days. This likely indicates an audit logging misconfiguration rather than no activity. Requires immediate investigation.",
    severity: "critical",
    status: "open",
    category: "Audit Trail",
    affected_firms: ["MEA"],
    assignee: nil,
    opened_at: ~U[2026-05-04 11:00:00Z]
  },
  %{
    external_ref: nil,
    title: "MEA: 2 deletion requests approaching SLA",
    description: "2 data deletion requests for Meadows & Associates have been open for 25+ days. SLA requires completion within 30 days. Risk of breach if not acted on immediately.",
    severity: "high",
    status: "open",
    category: "Compliance",
    affected_firms: ["MEA"],
    assignee: nil,
    opened_at: ~U[2026-05-01 08:00:00Z]
  },
  %{
    external_ref: nil,
    title: "BRT: 12 records past 7-year retention window",
    description: "Bright Stone CPAs has 12 contact records older than 7 years that have not been archived. Retention policy requires archival within 30 days of the window passing.",
    severity: "medium",
    status: "open",
    category: "Compliance",
    affected_firms: ["BRT"],
    assignee: nil,
    opened_at: ~U[2026-04-30 14:00:00Z]
  },
]

Enum.each(incidents_data, fn attrs ->
  existing =
    if attrs[:external_ref] do
      Repo.get_by(Incident, external_ref: attrs[:external_ref])
    else
      import Ecto.Query
      Repo.one(from i in Incident, where: i.title == ^attrs.title, limit: 1)
    end

  unless existing do
    Incidents.create_incident(Map.new(attrs, fn {k, v} -> {Atom.to_string(k), v} end))
  end
end)

IO.puts("✓ Seed complete")
