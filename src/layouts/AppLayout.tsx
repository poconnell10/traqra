import { NavLink, Outlet } from 'react-router-dom'
import { cn } from '@/shared/lib/utils'
import {
  LayoutDashboard,
  Building2,
  Users,
  Tag,
  Briefcase,
  Globe,
  ScrollText,
} from 'lucide-react'

// Navy is the primary structural color for nav/sidebars (§3.1). Active state uses
// gold per §3.4 (signature accent — active states/highlights).
const NAV = [
  { to: '/dashboard', label: 'Dashboard', icon: LayoutDashboard },
  { to: '/properties/new', label: 'New Property', icon: Building2 },
  { to: '/admin/users', label: 'Users', icon: Users },
  { to: '/admin/brands', label: 'Brands', icon: Tag },
  { to: '/admin/owners', label: 'Owners', icon: Briefcase },
  { to: '/admin/regions', label: 'Regions', icon: Globe },
  { to: '/logs', label: 'Logs', icon: ScrollText },
]

export function AppLayout() {
  return (
    <div className="flex h-full">
      <aside className="flex w-60 flex-col bg-navy text-white">
        <div className="flex h-16 items-center gap-2 px-5">
          <span className="text-xl font-bold text-gold">Revploy</span>
        </div>
        <nav className="flex-1 space-y-1 px-3 py-2">
          {NAV.map(({ to, label, icon: Icon }) => (
            <NavLink
              key={to}
              to={to}
              className={({ isActive }) =>
                cn(
                  'flex items-center gap-3 rounded-md px-3 py-2 text-sm font-medium transition-colors',
                  isActive
                    ? 'bg-navy-light text-gold'
                    : 'text-white/80 hover:bg-navy-light hover:text-white',
                )
              }
            >
              <Icon size={18} />
              {label}
            </NavLink>
          ))}
        </nav>
        <div className="px-5 py-4 text-xs text-white/50">FPG Internal · v1.1</div>
      </aside>

      <main className="flex-1 overflow-auto bg-gray-50">
        <Outlet />
      </main>
    </div>
  )
}

/** Standard page wrapper with heading (§3.3 — page headings use --font-size-xl). */
export function Page({
  title,
  actions,
  children,
}: {
  title: string
  actions?: React.ReactNode
  children: React.ReactNode
}) {
  return (
    <div className="mx-auto max-w-7xl px-6 py-6">
      <div className="mb-6 flex items-center justify-between">
        <h1 className="text-xl font-semibold text-gray-900">{title}</h1>
        {actions}
      </div>
      {children}
    </div>
  )
}
