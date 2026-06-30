import { Link } from 'react-router-dom'
import { Page } from '@/layouts/AppLayout'
import { Card } from '@/shared/components/primitives/Card'
import { Button } from '@/shared/components/primitives/Button'
import { Badge } from '@/shared/components/primitives/Badge'
import { TtvBadge, RiskBadge } from '@/shared/components/primitives/StatusBadge'
import { useProperties } from '@/shared/hooks/useProperties'
import { usePropertyTtv } from '@/shared/hooks/useTtv'
import { formatDate, daysSince } from '@/shared/lib/utils'
import type { Property } from '@/shared/types/database'

// Business Dashboard — single view of all properties across lifecycle states (§9.1).
export function Dashboard() {
  const { data: properties, isLoading, error } = useProperties()

  return (
    <Page
      title="Business Dashboard"
      actions={
        <Button asChild>
          <Link to="/properties/new">New Property</Link>
        </Button>
      }
    >
      <Card className="overflow-x-auto">
        <table className="w-full text-sm">
          <thead>
            <tr className="border-b border-gray-100 text-left text-xs text-gray-400">
              <th className="px-4 py-3">Code</th>
              <th className="px-4 py-3">Property</th>
              <th className="px-4 py-3">State</th>
              <th className="px-4 py-3">Phase</th>
              <th className="px-4 py-3">Salesforce ID</th>
              <th className="px-4 py-3">IN-Gauge ID</th>
              <th className="px-4 py-3">Start</th>
              <th className="px-4 py-3">Data</th>
              <th className="px-4 py-3">Config</th>
              <th className="px-4 py-3">Prov</th>
              <th className="px-4 py-3">Overall</th>
              <th className="px-4 py-3">Risk</th>
              <th className="px-4 py-3">Days</th>
            </tr>
          </thead>
          <tbody>
            {isLoading && (
              <tr>
                <td colSpan={13} className="px-4 py-8 text-center text-gray-400">
                  Loading properties…
                </td>
              </tr>
            )}
            {error && (
              <tr>
                <td colSpan={13} className="px-4 py-8 text-center text-danger">
                  Failed to load. Check Supabase configuration in .env.local.
                </td>
              </tr>
            )}
            {properties?.length === 0 && !isLoading && (
              <tr>
                <td colSpan={13} className="px-4 py-8 text-center text-gray-400">
                  No properties yet. Create the first one to begin onboarding.
                </td>
              </tr>
            )}
            {properties?.map((p) => <DashboardRow key={p.id} property={p} />)}
          </tbody>
        </table>
      </Card>
    </Page>
  )
}

function DashboardRow({ property }: { property: Property }) {
  const { data: ttv } = usePropertyTtv(property.id)
  const days = daysSince(property.start_date)

  return (
    <tr className="border-b border-gray-100 hover:bg-gray-50">
      <td className="px-4 py-3">
        <span className="data-code">{property.code}</span>
      </td>
      <td className="px-4 py-3">
        <Link to={`/properties/${property.id}`} className="font-medium text-navy hover:underline">
          {property.name}
        </Link>
      </td>
      <td className="px-4 py-3">
        <Badge color={property.lifecycle_state === 'activated' ? 'success' : property.lifecycle_state === 'archived' ? 'muted' : 'info'}>
          {property.lifecycle_state}
        </Badge>
      </td>
      <td className="px-4 py-3">
        {property.phase_current ? <Badge color="info">{property.phase_current}</Badge> : '—'}
      </td>
      <td className="px-4 py-3 data-code">{property.salesforce_id ?? '—'}</td>
      <td className="px-4 py-3 data-code">{property.ingauge_id ?? '—'}</td>
      <td className="px-4 py-3">{formatDate(property.start_date)}</td>
      <td className="px-4 py-3"><TtvBadge score={ttv?.data ?? null} /></td>
      <td className="px-4 py-3"><TtvBadge score={ttv?.configuration ?? null} /></td>
      <td className="px-4 py-3"><TtvBadge score={ttv?.provisioning ?? null} /></td>
      <td className="px-4 py-3"><TtvBadge score={ttv?.overall ?? null} /></td>
      <td className="px-4 py-3">{ttv ? <RiskBadge risk={ttv.risk} /> : '—'}</td>
      <td className="px-4 py-3">{days ?? '—'}</td>
    </tr>
  )
}
