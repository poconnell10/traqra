import { SpecStub } from '@/shared/components/SpecStub'

// Region management (§8 /admin/regions). Metadata on properties (Guardrail #1);
// regions also participate in RBAC scope resolution (has_permission).
export function Regions() {
  return (
    <SpecStub
      title="Region Management"
      specRef="§4.3 / §5 (scope)"
      planned={[
        'List and manage regions (region:manage)',
        'Regions back region-scoped role assignments (scope_type = region)',
        'Auto display code; regions are property metadata',
      ]}
    />
  )
}
