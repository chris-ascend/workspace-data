import { useState, useEffect, useCallback } from 'react';
import { governanceApi } from '../api/governance';
import type { CheckRunSummary, Firm, Severity, CheckStatus } from '../types';
import SeverityBadge from '../components/SeverityBadge';
import StatusBadge from '../components/StatusBadge';
import { RefreshCw, CheckCircle, XCircle, AlertCircle } from 'lucide-react';
import { formatDistanceToNow } from 'date-fns';

type GroupedChecks = Record<string, CheckRunSummary[]>;

const SEVERITY_ORDER: Severity[] = ['critical', 'high', 'medium', 'low'];

function groupByCategory(runs: CheckRunSummary[]): GroupedChecks {
  return runs.reduce<GroupedChecks>((acc, run) => {
    const cat = run.check_category;
    acc[cat] = [...(acc[cat] ?? []), run];
    return acc;
  }, {});
}

function checkPassRate(runs: CheckRunSummary[]) {
  const total = runs.length;
  const passed = runs.filter(r => r.passed).length;
  return { passed, failed: total - passed, total };
}

export default function ChecksPage() {
  const [summary, setSummary] = useState<CheckRunSummary[]>([]);
  const [firms, setFirms] = useState<Firm[]>([]);
  const [selectedFirm, setSelectedFirm] = useState<string>('all');
  const [running, setRunning] = useState(false);
  const [loading, setLoading] = useState(true);

  const load = useCallback(async () => {
    const [s, f] = await Promise.all([governanceApi.getCheckSummary(), governanceApi.getFirms()]);
    setSummary(s);
    setFirms(f);
    setLoading(false);
  }, []);

  useEffect(() => { load(); }, [load]);

  const filtered = selectedFirm === 'all'
    ? summary
    : summary.filter(r => r.firm_slug === selectedFirm);

  const grouped = groupByCategory(filtered);
  const { passed, failed } = checkPassRate(filtered);

  async function handleRunAll() {
    setRunning(true);
    await governanceApi.runAllChecks();
    setTimeout(async () => {
      await load();
      setRunning(false);
    }, 3000);
  }

  if (loading) return <div className="text-ascend-muted text-sm p-8">Loading checks…</div>;

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-xl font-bold text-ascend-navy">Governance Checks</h1>
          <p className="text-sm text-ascend-muted mt-0.5">
            {passed} passed · {failed} failing across {firms.length} firms
          </p>
        </div>
        <div className="flex items-center gap-3">
          <select
            value={selectedFirm}
            onChange={e => setSelectedFirm(e.target.value)}
            className="text-sm border border-gray-200 rounded-lg px-3 py-2 bg-white text-ascend-navy"
          >
            <option value="all">All Firms</option>
            {firms.map(f => <option key={f.slug} value={f.slug}>{f.name}</option>)}
          </select>
          <button
            onClick={handleRunAll}
            disabled={running}
            className="flex items-center gap-2 bg-ascend-blue text-white px-4 py-2 rounded-lg text-sm font-medium hover:bg-ascend-navy transition-colors disabled:opacity-50"
          >
            <RefreshCw className={`w-4 h-4 ${running ? 'animate-spin' : ''}`} />
            {running ? 'Running…' : 'Run All Checks'}
          </button>
        </div>
      </div>

      {/* Category groups */}
      {Object.entries(grouped)
        .sort(([a], [b]) => a.localeCompare(b))
        .map(([category, runs]) => {
          const sorted = [...runs].sort((a, b) =>
            SEVERITY_ORDER.indexOf(a.check_severity) - SEVERITY_ORDER.indexOf(b.check_severity)
          );
          const { passed: catPassed, failed: catFailed } = checkPassRate(runs);

          return (
            <div key={category} className="card overflow-hidden">
              <div className="flex items-center justify-between px-5 py-3 border-b border-gray-100 bg-gray-50">
                <h2 className="font-semibold text-ascend-navy text-sm">{category}</h2>
                <div className="flex items-center gap-3 text-xs">
                  <span className="flex items-center gap-1 text-green-600">
                    <CheckCircle className="w-3.5 h-3.5" /> {catPassed} passed
                  </span>
                  {catFailed > 0 && (
                    <span className="flex items-center gap-1 text-red-600">
                      <XCircle className="w-3.5 h-3.5" /> {catFailed} failing
                    </span>
                  )}
                </div>
              </div>

              <div className="divide-y divide-gray-50">
                {sorted.map(run => (
                  <div key={`${run.check_id}-${run.firm_id ?? 'global'}`}
                    className={`flex items-center gap-4 px-5 py-3 ${run.passed ? '' : 'bg-red-50/30'}`}
                  >
                    <div className="w-5 shrink-0">
                      {run.passed
                        ? <CheckCircle className="w-4 h-4 text-green-500" />
                        : run.status === 'error'
                        ? <AlertCircle className="w-4 h-4 text-orange-500" />
                        : <XCircle className="w-4 h-4 text-red-500" />
                      }
                    </div>

                    <div className="flex-1 min-w-0">
                      <div className="flex items-center gap-2">
                        <span className="text-sm font-medium text-ascend-navy">{run.check_name}</span>
                        <SeverityBadge severity={run.check_severity} />
                      </div>
                      {run.firm_name && (
                        <div className="text-xs text-ascend-muted mt-0.5">{run.firm_name}</div>
                      )}
                    </div>

                    <div className="text-right shrink-0">
                      {!run.passed && run.result_count != null && run.result_count > 0 && (
                        <div className="text-sm font-bold text-red-600">{run.result_count.toLocaleString()} records</div>
                      )}
                      <div className="text-xs text-ascend-muted mt-0.5">
                        {run.ran_at ? formatDistanceToNow(new Date(run.ran_at), { addSuffix: true }) : '—'}
                      </div>
                    </div>

                    <StatusBadge status={run.status as CheckStatus} />
                  </div>
                ))}
              </div>
            </div>
          );
        })}
    </div>
  );
}
