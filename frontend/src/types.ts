export type Severity = 'critical' | 'high' | 'medium' | 'low';
export type IncidentStatus = 'open' | 'investigating' | 'resolved' | 'closed';
export type CheckStatus = 'passed' | 'failed' | 'error' | 'pending' | 'running';

export interface Firm {
  id: string;
  slug: string;
  name: string;
  status: string;
  onboarded_at: string | null;
}

export interface GovernanceCheck {
  id: string;
  slug: string;
  name: string;
  description: string;
  category: string;
  severity: Severity;
  firm_scope: 'per_firm' | 'global';
  enabled: boolean;
}

export interface CheckRunSummary {
  run_id: string;
  check_id: string;
  check_slug: string;
  check_name: string;
  check_category: string;
  check_severity: Severity;
  firm_id: string | null;
  firm_slug: string | null;
  firm_name: string | null;
  status: CheckStatus;
  passed: boolean;
  result_count: number;
  ran_at: string;
}

export interface Incident {
  id: string;
  external_ref: string | null;
  title: string;
  description: string | null;
  severity: Severity;
  status: IncidentStatus;
  category: string | null;
  affected_firms: string[];
  assignee: string | null;
  opened_at: string;
  resolved_at: string | null;
  resolution_notes: string | null;
  inserted_at: string;
  updated_at: string;
}

export interface IncidentStats {
  total: number;
  open: number;
  critical: number;
  investigating: number;
}
