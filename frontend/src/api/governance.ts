import { api } from './client';
import type { Firm, GovernanceCheck, CheckRunSummary, Incident, IncidentStats } from '../types';

export const governanceApi = {
  getFirms: () => api.get<{ data: Firm[] }>('/firms').then(r => r.data),

  getChecks: () => api.get<{ data: GovernanceCheck[] }>('/checks').then(r => r.data),

  getCheckSummary: () =>
    api.get<{ data: CheckRunSummary[] }>('/checks/summary').then(r => r.data),

  runAllChecks: () => api.post<{ ok: boolean }>('/checks/run'),

  getIncidents: (params?: { status?: string; severity?: string }) => {
    const qs = params
      ? '?' + new URLSearchParams(Object.entries(params).filter(([, v]) => v != null) as [string, string][]).toString()
      : '';
    return api.get<{ data: Incident[]; stats: IncidentStats }>(`/incidents${qs}`);
  },

  getIncident: (id: string) =>
    api.get<{ data: Incident }>(`/incidents/${id}`).then(r => r.data),

  createIncident: (attrs: Partial<Incident>) =>
    api.post<{ data: Incident }>('/incidents', { incident: attrs }).then(r => r.data),

  updateIncident: (id: string, attrs: Partial<Incident>) =>
    api.patch<{ data: Incident }>(`/incidents/${id}`, { incident: attrs }).then(r => r.data),
};
