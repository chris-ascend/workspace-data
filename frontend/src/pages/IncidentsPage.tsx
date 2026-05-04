import { useState, useEffect, useCallback } from 'react';
import { governanceApi } from '../api/governance';
import type { Incident, IncidentStats, Severity, IncidentStatus } from '../types';
import SeverityBadge from '../components/SeverityBadge';
import StatusBadge from '../components/StatusBadge';
import StatCard from '../components/StatCard';
import { AlertTriangle, Plus, X, ChevronDown, ChevronUp } from 'lucide-react';
import { formatDistanceToNow, format } from 'date-fns';

const SEVERITY_ORDER: Severity[] = ['critical', 'high', 'medium', 'low'];

function IncidentRow({ incident, onUpdate }: { incident: Incident; onUpdate: () => void }) {
  const [expanded, setExpanded] = useState(false);
  const [updating, setUpdating] = useState(false);

  async function transition(status: IncidentStatus) {
    setUpdating(true);
    await governanceApi.updateIncident(incident.id, { status });
    onUpdate();
    setUpdating(false);
  }

  const nextActions: { label: string; status: IncidentStatus }[] = (() => {
    switch (incident.status) {
      case 'open': return [{ label: 'Start Investigating', status: 'investigating' }];
      case 'investigating': return [{ label: 'Mark Resolved', status: 'resolved' }];
      case 'resolved': return [{ label: 'Close', status: 'closed' }];
      default: return [];
    }
  })();

  return (
    <div className={`border-b border-gray-100 last:border-0 ${!incident.resolved_at && incident.severity === 'critical' ? 'bg-red-50/20' : ''}`}>
      <div
        className="flex items-start gap-4 px-5 py-4 cursor-pointer hover:bg-gray-50 transition-colors"
        onClick={() => setExpanded(e => !e)}
      >
        <div className="mt-0.5 shrink-0">
          {expanded ? <ChevronUp className="w-4 h-4 text-ascend-muted" /> : <ChevronDown className="w-4 h-4 text-ascend-muted" />}
        </div>

        <div className="flex-1 min-w-0">
          <div className="flex items-center gap-2 flex-wrap">
            {incident.external_ref && (
              <span className="font-mono text-xs bg-gray-100 text-ascend-muted px-1.5 py-0.5 rounded">
                {incident.external_ref}
              </span>
            )}
            <span className="text-sm font-semibold text-ascend-navy">{incident.title}</span>
          </div>
          <div className="flex items-center gap-2 mt-1 flex-wrap">
            <SeverityBadge severity={incident.severity} />
            <StatusBadge status={incident.status} />
            {incident.category && (
              <span className="text-xs text-ascend-muted">{incident.category}</span>
            )}
            {incident.affected_firms.length > 0 && (
              <div className="flex gap-1">
                {incident.affected_firms.map(f => (
                  <span key={f} className="text-xs bg-ascend-sky/20 text-ascend-navy px-1.5 py-0.5 rounded font-mono">
                    {f}
                  </span>
                ))}
              </div>
            )}
          </div>
        </div>

        <div className="text-xs text-ascend-muted shrink-0 text-right">
          <div>{formatDistanceToNow(new Date(incident.opened_at), { addSuffix: true })}</div>
          {incident.assignee && <div className="mt-0.5">→ {incident.assignee}</div>}
        </div>
      </div>

      {expanded && (
        <div className="px-5 pb-4 space-y-3 bg-gray-50/50">
          {incident.description && (
            <p className="text-sm text-ascend-muted leading-relaxed">{incident.description}</p>
          )}
          <div className="text-xs text-ascend-muted">
            Opened {format(new Date(incident.opened_at), 'MMM d, yyyy HH:mm')}
            {incident.resolved_at && (
              <> · Resolved {format(new Date(incident.resolved_at), 'MMM d, yyyy HH:mm')}</>
            )}
          </div>
          {nextActions.length > 0 && (
            <div className="flex gap-2">
              {nextActions.map(action => (
                <button
                  key={action.status}
                  onClick={e => { e.stopPropagation(); transition(action.status); }}
                  disabled={updating}
                  className="text-xs font-medium bg-ascend-blue text-white px-3 py-1.5 rounded hover:bg-ascend-navy transition-colors disabled:opacity-50"
                >
                  {action.label}
                </button>
              ))}
            </div>
          )}
        </div>
      )}
    </div>
  );
}

function NewIncidentModal({ onClose, onCreated }: { onClose: () => void; onCreated: () => void }) {
  const [form, setForm] = useState({
    title: '', description: '', severity: 'medium' as Severity,
    category: '', affected_firms: '', external_ref: '', assignee: '',
  });
  const [saving, setSaving] = useState(false);

  async function submit(e: React.FormEvent) {
    e.preventDefault();
    setSaving(true);
    await governanceApi.createIncident({
      ...form,
      affected_firms: form.affected_firms.split(',').map(s => s.trim()).filter(Boolean),
    });
    onCreated();
    onClose();
  }

  return (
    <div className="fixed inset-0 bg-black/30 flex items-center justify-center z-50 p-4">
      <div className="bg-white rounded-2xl shadow-xl w-full max-w-lg">
        <div className="flex items-center justify-between px-6 py-4 border-b border-gray-100">
          <h2 className="font-bold text-ascend-navy">New Incident</h2>
          <button onClick={onClose}><X className="w-4 h-4 text-ascend-muted" /></button>
        </div>
        <form onSubmit={submit} className="p-6 space-y-4">
          <div className="grid grid-cols-2 gap-4">
            <div>
              <label className="text-xs font-semibold text-ascend-muted uppercase tracking-wide">Ref (e.g. CB-110)</label>
              <input value={form.external_ref} onChange={e => setForm(f => ({ ...f, external_ref: e.target.value }))}
                className="mt-1 w-full border border-gray-200 rounded-lg px-3 py-2 text-sm" placeholder="CB-110" />
            </div>
            <div>
              <label className="text-xs font-semibold text-ascend-muted uppercase tracking-wide">Severity</label>
              <select value={form.severity} onChange={e => setForm(f => ({ ...f, severity: e.target.value as Severity }))}
                className="mt-1 w-full border border-gray-200 rounded-lg px-3 py-2 text-sm bg-white">
                {(['critical', 'high', 'medium', 'low'] as Severity[]).map(s => <option key={s} value={s}>{s}</option>)}
              </select>
            </div>
          </div>
          <div>
            <label className="text-xs font-semibold text-ascend-muted uppercase tracking-wide">Title *</label>
            <input required value={form.title} onChange={e => setForm(f => ({ ...f, title: e.target.value }))}
              className="mt-1 w-full border border-gray-200 rounded-lg px-3 py-2 text-sm" placeholder="Brief description of the issue" />
          </div>
          <div>
            <label className="text-xs font-semibold text-ascend-muted uppercase tracking-wide">Description</label>
            <textarea value={form.description} onChange={e => setForm(f => ({ ...f, description: e.target.value }))}
              rows={3} className="mt-1 w-full border border-gray-200 rounded-lg px-3 py-2 text-sm resize-none"
              placeholder="Root cause, impact, steps to reproduce…" />
          </div>
          <div className="grid grid-cols-2 gap-4">
            <div>
              <label className="text-xs font-semibold text-ascend-muted uppercase tracking-wide">Affected Firms</label>
              <input value={form.affected_firms} onChange={e => setForm(f => ({ ...f, affected_firms: e.target.value }))}
                className="mt-1 w-full border border-gray-200 rounded-lg px-3 py-2 text-sm" placeholder="ODC, LMC" />
            </div>
            <div>
              <label className="text-xs font-semibold text-ascend-muted uppercase tracking-wide">Category</label>
              <input value={form.category} onChange={e => setForm(f => ({ ...f, category: e.target.value }))}
                className="mt-1 w-full border border-gray-200 rounded-lg px-3 py-2 text-sm" placeholder="Pipeline Integrity" />
            </div>
          </div>
          <div className="flex justify-end gap-3 pt-2">
            <button type="button" onClick={onClose} className="text-sm text-ascend-muted hover:text-ascend-navy">Cancel</button>
            <button type="submit" disabled={saving}
              className="bg-ascend-blue text-white px-4 py-2 rounded-lg text-sm font-medium hover:bg-ascend-navy transition-colors disabled:opacity-50">
              {saving ? 'Creating…' : 'Create Incident'}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}

export default function IncidentsPage() {
  const [incidents, setIncidents] = useState<Incident[]>([]);
  const [stats, setStats] = useState<IncidentStats | null>(null);
  const [statusFilter, setStatusFilter] = useState('');
  const [showNew, setShowNew] = useState(false);
  const [loading, setLoading] = useState(true);

  const load = useCallback(async () => {
    const result = await governanceApi.getIncidents(statusFilter ? { status: statusFilter } : undefined);
    setIncidents(result.data);
    setStats(result.stats);
    setLoading(false);
  }, [statusFilter]);

  useEffect(() => { load(); }, [load]);

  const sorted = [...incidents].sort(
    (a, b) => SEVERITY_ORDER.indexOf(a.severity) - SEVERITY_ORDER.indexOf(b.severity)
  );

  if (loading) return <div className="text-ascend-muted text-sm p-8">Loading incidents…</div>;

  return (
    <div className="space-y-6">
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-xl font-bold text-ascend-navy">Incident Registry</h1>
          <p className="text-sm text-ascend-muted mt-0.5">Data integrity issues tracked to resolution</p>
        </div>
        <button
          onClick={() => setShowNew(true)}
          className="flex items-center gap-2 bg-ascend-blue text-white px-4 py-2 rounded-lg text-sm font-medium hover:bg-ascend-navy transition-colors"
        >
          <Plus className="w-4 h-4" /> New Incident
        </button>
      </div>

      {stats && (
        <div className="grid grid-cols-2 sm:grid-cols-4 gap-4">
          <StatCard label="Total" value={stats.total} icon={<AlertTriangle className="w-5 h-5" />} />
          <StatCard label="Open" value={stats.open} accent={stats.open > 0 ? 'red' : 'green'} icon={<AlertTriangle className="w-5 h-5" />} />
          <StatCard label="Critical Open" value={stats.critical} accent={stats.critical > 0 ? 'red' : 'green'} icon={<AlertTriangle className="w-5 h-5" />} />
          <StatCard label="Investigating" value={stats.investigating} accent={stats.investigating > 0 ? 'blue' : 'default'} icon={<AlertTriangle className="w-5 h-5" />} />
        </div>
      )}

      <div className="flex gap-2 text-sm">
        {(['', 'open', 'investigating', 'resolved', 'closed'] as const).map(s => (
          <button
            key={s}
            onClick={() => setStatusFilter(s)}
            className={`px-3 py-1.5 rounded-lg font-medium transition-colors ${
              statusFilter === s
                ? 'bg-ascend-blue text-white'
                : 'bg-white border border-gray-200 text-ascend-muted hover:text-ascend-navy'
            }`}
          >
            {s || 'All'}
          </button>
        ))}
      </div>

      <div className="card overflow-hidden">
        {sorted.length === 0 ? (
          <div className="p-8 text-center text-sm text-ascend-muted">No incidents found.</div>
        ) : (
          sorted.map(incident => (
            <IncidentRow key={incident.id} incident={incident} onUpdate={load} />
          ))
        )}
      </div>

      {showNew && <NewIncidentModal onClose={() => setShowNew(false)} onCreated={load} />}
    </div>
  );
}
