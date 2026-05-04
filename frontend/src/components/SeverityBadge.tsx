import type { Severity } from '../types';

const MAP: Record<Severity, string> = {
  critical: 'bg-red-100 text-red-700 border-red-200',
  high:     'bg-orange-100 text-orange-700 border-orange-200',
  medium:   'bg-yellow-100 text-yellow-700 border-yellow-200',
  low:      'bg-green-100 text-green-700 border-green-200',
};

export default function SeverityBadge({ severity }: { severity: Severity }) {
  return (
    <span className={`text-xs font-semibold px-2 py-0.5 rounded border ${MAP[severity]} capitalize`}>
      {severity}
    </span>
  );
}
