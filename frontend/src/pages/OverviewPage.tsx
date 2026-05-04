import { useState, useEffect } from 'react';
import { governanceApi } from '../api/governance';
import type { CheckRunSummary, Incident, IncidentStats, Severity } from '../types';
import SeverityBadge from '../components/SeverityBadge';
import StatusBadge from '../components/StatusBadge';
import StatCard from '../components/StatCard';
import { Shield, AlertTriangle, CheckCircle, XCircle, Activity } from 'lucide-react';
import { formatDistanceToNow } from 'date-fns';
import { BarChart, Bar, XAxis, YAxis, Tooltip, ResponsiveContainer, Cell } from 'recharts';
import { useNavigate } from 'react-router-dom';

const SEVERITY_ORDER: Severity[] = ['critical', 'high', 'medium', 'low'];

export default function OverviewPage() {
  const navigate = useNavigate();
  const [summary, setSummary] = useState<CheckRunSummary[]>([]);
  const [incidents, setIncidents] = useState<Incident[]>([]);
  const [stats, setStats] = useState<IncidentStats | null>(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    Promise.all([
      governanceApi.getCheckSummary(),
      governanceApi.getIncidents({ status: 'open' }),
    ]).then(([s, i]) => {
      setSummary(s);
      setIncidents(i.data);
      setStats(i.stats);
      setLoading(false);
    });
  }, []);

  if (loading) return <div className="text-ascend-muted text-sm p-8">Loading…</div>;

  const totalChecks = summary.length;
  const failingChecks = summary.filter(r => !r.passed).length;
  const passingChecks = totalChecks - failingChecks;
  const passRate = totalChecks > 0 ? Math.round((passingChecks / totalChecks) * 100) : 100;

  // Firm health: count fails per firm
  const firmFails: Record<string, { slug: string; name: string; fails: number; total: number }> = {};
  for (const run of summary) {
    if (!run.firm_slug) continue;
    if (!firmFails[run.firm_slug]) {
      firmFails[run.firm_slug] = { slug: run.firm_slug, name: run.firm_name ?? run.firm_slug, fails: 0, total: 0 };
    }
    firmFails[run.firm_slug].total++;
    if (!run.passed) firmFails[run.firm_slug].fails++;
  }

  const firmData = Object.values(firmFails)
    .sort((a, b) => b.fails - a.fails)
    .slice(0, 8);

  const openCritical = incidents.filter(i => i.severity === 'critical');
  const openHigh = incidents.filter(i => i.severity === 'high');

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-xl font-bold text-ascend-navy">Overview</h1>
        <p className="text-sm text-ascend-muted mt-0.5">Platform-wide data governance health</p>
      </div>

      {/* KPIs */}
      <div className="grid grid-cols-2 sm:grid-cols-4 gap-4">
        <StatCard
          label="Check Pass Rate"
          value={`${passRate}%`}
          sub={`${passingChecks} / ${totalChecks} checks passing`}
          icon={<Shield className="w-5 h-5" />}
          accent={passRate >= 90 ? 'green' : passRate >= 70 ? 'yellow' : 'red'}
        />
        <StatCard
          label="Failing Checks"
          value={failingChecks}
          sub="require attention"
          icon={<XCircle className="w-5 h-5" />}
          accent={failingChecks === 0 ? 'green' : failingChecks <= 3 ? 'yellow' : 'red'}
        />
        <StatCard
          label="Open Incidents"
          value={stats?.open ?? 0}
          sub={stats?.critical ? `${stats.critical} critical` : 'none critical'}
          icon={<AlertTriangle className="w-5 h-5" />}
          accent={(stats?.critical ?? 0) > 0 ? 'red' : (stats?.open ?? 0) > 0 ? 'yellow' : 'green'}
        />
        <StatCard
          label="Investigating"
          value={stats?.investigating ?? 0}
          sub="incidents in progress"
          icon={<Activity className="w-5 h-5" />}
          accent={(stats?.investigating ?? 0) > 0 ? 'blue' : 'default'}
        />
      </div>

      {/* Firm health bar chart + open incidents */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
        <div className="card p-5">
          <h2 className="text-sm font-semibold text-ascend-navy mb-4">Failing Checks by Firm</h2>
          <ResponsiveContainer width="100%" height={200}>
            <BarChart data={firmData} layout="vertical" margin={{ left: 10, right: 20 }}>
              <XAxis type="number" tick={{ fontSize: 11, fill: '#4a5464' }} axisLine={false} tickLine={false} />
              <YAxis type="category" dataKey="name" tick={{ fontSize: 11, fill: '#4a5464' }} axisLine={false} tickLine={false} width={110} />
              <Tooltip
                formatter={(v: number) => [`${v} failing`, 'Checks']}
                contentStyle={{ fontSize: 12, borderRadius: 8, border: '1px solid #e5e7eb' }}
              />
              <Bar dataKey="fails" radius={[0, 4, 4, 0]}>
                {firmData.map(firm => (
                  <Cell
                    key={firm.slug}
                    fill={firm.fails === 0 ? '#89ffc7' : firm.fails >= 4 ? '#dc2626' : '#ea580c'}
                  />
                ))}
              </Bar>
            </BarChart>
          </ResponsiveContainer>
        </div>

        <div className="card overflow-hidden">
          <div className="flex items-center justify-between px-5 py-3 border-b border-gray-100">
            <h2 className="text-sm font-semibold text-ascend-navy">Open Incidents</h2>
            <button onClick={() => navigate('/incidents')} className="text-xs text-ascend-blue hover:underline">
              View all →
            </button>
          </div>
          <div className="divide-y divide-gray-50">
            {incidents.length === 0 ? (
              <div className="p-5 text-sm text-ascend-muted flex items-center gap-2">
                <CheckCircle className="w-4 h-4 text-green-500" /> No open incidents
              </div>
            ) : (
              [...incidents]
                .sort((a, b) => SEVERITY_ORDER.indexOf(a.severity) - SEVERITY_ORDER.indexOf(b.severity))
                .slice(0, 6)
                .map(i => (
                  <div key={i.id} className="px-5 py-3 flex items-start gap-3">
                    <SeverityBadge severity={i.severity} />
                    <div className="flex-1 min-w-0">
                      <div className="text-sm font-medium text-ascend-navy truncate">{i.title}</div>
                      <div className="text-xs text-ascend-muted mt-0.5">
                        {formatDistanceToNow(new Date(i.opened_at), { addSuffix: true })}
                        {i.external_ref && ` · ${i.external_ref}`}
                      </div>
                    </div>
                    <StatusBadge status={i.status} />
                  </div>
                ))
            )}
          </div>
        </div>
      </div>

      {/* Critical / high alerts */}
      {(openCritical.length > 0 || openHigh.length > 0) && (
        <div className="space-y-2">
          <h2 className="text-sm font-semibold text-ascend-navy">Needs Immediate Attention</h2>
          {[...openCritical, ...openHigh].map(i => (
            <div key={i.id}
              className={`card px-5 py-4 flex items-start gap-4 ${i.severity === 'critical' ? 'border-red-200 bg-red-50/30' : 'border-orange-200 bg-orange-50/20'}`}
            >
              <SeverityBadge severity={i.severity} />
              <div className="flex-1 min-w-0">
                <div className="flex items-center gap-2">
                  {i.external_ref && (
                    <span className="font-mono text-xs bg-white border border-gray-200 px-1.5 py-0.5 rounded text-ascend-muted">
                      {i.external_ref}
                    </span>
                  )}
                  <span className="text-sm font-semibold text-ascend-navy">{i.title}</span>
                </div>
                {i.description && (
                  <p className="text-xs text-ascend-muted mt-1 line-clamp-2">{i.description}</p>
                )}
                <div className="flex gap-1 mt-2">
                  {i.affected_firms.map(f => (
                    <span key={f} className="font-mono text-xs bg-white border border-gray-200 px-1.5 py-0.5 rounded">
                      {f}
                    </span>
                  ))}
                </div>
              </div>
              <button
                onClick={() => navigate('/incidents')}
                className="text-xs text-ascend-blue hover:underline shrink-0"
              >
                View →
              </button>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}
