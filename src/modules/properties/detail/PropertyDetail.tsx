import { Link, useParams } from 'react-router-dom'
import { Page } from '@/layouts/AppLayout'
import { Card, CardContent, CardHeader, CardTitle } from '@/shared/components/primitives/Card'
import { Badge } from '@/shared/components/primitives/Badge'
import { TtvBadge, RiskBadge } from '@/shared/components/primitives/StatusBadge'
import { useProperty } from '@/shared/hooks/useProperties'
import { usePropertyTtv } from '@/shared/hooks/useTtv'

// Property Detail — Overview tab (§9.2). Tasks / Journal / Settings are sibling
// routes; this renders the Overview plus tab navigation.
export function PropertyDetail() {
  const { id } = useParams()
  const { data: property } = useProperty(id)
  const { data: ttv } = usePropertyTtv(id)

  return (
    <Page title={property?.name ?? 'Property'}>
      <nav className="mb-4 flex gap-4 border-b border-gray-100 text-sm">
        <span className="border-b-2 border-gold pb-2 font-medium text-navy">Overview</span>
        <Link to={`/properties/${id}/tasks`} className="pb-2 text-gray-400 hover:text-navy">Tasks</Link>
        <Link to={`/properties/${id}/journal`} className="pb-2 text-gray-400 hover:text-navy">Journal</Link>
        <Link to={`/properties/${id}/settings`} className="pb-2 text-gray-400 hover:text-navy">Settings</Link>
      </nav>

      <div className="grid grid-cols-4 gap-4">
        <MetricCard label="Overall TTV" value={<TtvBadge score={ttv?.overall ?? null} />} />
        <MetricCard label="Risk" value={ttv ? <RiskBadge risk={ttv.risk} /> : '—'} />
        <MetricCard label="Phase" value={property?.phase_current ? <Badge color="info">{property.phase_current}</Badge> : '—'} />
        <MetricCard label="State" value={<Badge color="success">{property?.lifecycle_state ?? '—'}</Badge>} />
      </div>

      <Card className="mt-4">
        <CardHeader>
          <CardTitle>Property metadata</CardTitle>
        </CardHeader>
        <CardContent className="grid grid-cols-2 gap-y-2 text-sm md:grid-cols-3">
          <Meta label="Code" value={<span className="data-code">{property?.code}</span>} />
          <Meta label="Room count" value={property?.room_count ?? '—'} />
          <Meta label="Country" value={property?.country ?? '—'} />
          <Meta label="City" value={property?.city ?? '—'} />
          <Meta label="Salesforce ID" value={<span className="data-code">{property?.salesforce_id ?? '—'}</span>} />
          <Meta label="IN-Gauge ID" value={<span className="data-code">{property?.ingauge_id ?? '—'}</span>} />
        </CardContent>
      </Card>
    </Page>
  )
}

function MetricCard({ label, value }: { label: string; value: React.ReactNode }) {
  return (
    <Card>
      <CardContent>
        <div className="text-xs text-gray-400">{label}</div>
        <div className="mt-2 text-lg">{value}</div>
      </CardContent>
    </Card>
  )
}

function Meta({ label, value }: { label: string; value: React.ReactNode }) {
  return (
    <div>
      <div className="text-xs text-gray-400">{label}</div>
      <div className="text-gray-700">{value}</div>
    </div>
  )
}
