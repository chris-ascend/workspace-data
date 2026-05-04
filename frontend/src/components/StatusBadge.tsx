import type { IncidentStatus, CheckStatus } from '../types';

type Status = IncidentStatus | CheckStatus;

const MAP: Record<string, string> = {
  open:          'bg-red-50 text-red-700 border-red-200',
  investigating: 'bg-blue-50 text-ascend-blue border-blue-200',
  resolved:      'bg-green-50 text-green-700 border-green-200',
  closed:        'bg-gray-100 text-gray-500 border-gray-200',
  passed:        'bg-green-50 text-green-700 border-green-200',
  failed:        'bg-red-50 text-red-700 border-red-200',
  error:         'bg-orange-50 text-orange-700 border-orange-200',
  pending:       'bg-gray-50 text-gray-500 border-gray-200',
  running:       'bg-blue-50 text-ascend-blue border-blue-200',
};

export default function StatusBadge({ status }: { status: Status }) {
  return (
    <span className={`text-xs font-semibold px-2 py-0.5 rounded border capitalize ${MAP[status] ?? MAP['pending']}`}>
      {status}
    </span>
  );
}
