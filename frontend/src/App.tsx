import { Routes, Route, NavLink, useLocation } from 'react-router-dom';
import { Shield, CheckSquare, AlertTriangle, Database } from 'lucide-react';
import OverviewPage from './pages/OverviewPage';
import ChecksPage from './pages/ChecksPage';
import IncidentsPage from './pages/IncidentsPage';

const NAV = [
  { to: '/',          icon: Shield,       label: 'Overview' },
  { to: '/checks',    icon: CheckSquare,  label: 'Checks' },
  { to: '/incidents', icon: AlertTriangle, label: 'Incidents' },
];

export default function App() {
  const location = useLocation();

  return (
    <div className="min-h-screen flex flex-col">
      {/* Top nav */}
      <header className="bg-ascend-navy text-white px-6 py-3 flex items-center justify-between shrink-0">
        <div className="flex items-center gap-2.5">
          <Database className="w-4 h-4 text-ascend-sky" />
          <span className="font-bold text-base tracking-tight">Ascend · Data Governance</span>
        </div>
        <nav className="flex items-center gap-1">
          {NAV.map(({ to, icon: Icon, label }) => {
            const active = to === '/' ? location.pathname === '/' : location.pathname.startsWith(to);
            return (
              <NavLink
                key={to}
                to={to}
                className={`flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-sm font-medium transition-colors ${
                  active ? 'bg-white/15 text-white' : 'text-white/60 hover:text-white hover:bg-white/10'
                }`}
              >
                <Icon className="w-3.5 h-3.5" />
                {label}
              </NavLink>
            );
          })}
        </nav>
      </header>

      {/* Page content */}
      <main className="flex-1 max-w-6xl w-full mx-auto px-6 py-8">
        <Routes>
          <Route path="/" element={<OverviewPage />} />
          <Route path="/checks" element={<ChecksPage />} />
          <Route path="/incidents" element={<IncidentsPage />} />
        </Routes>
      </main>
    </div>
  );
}
