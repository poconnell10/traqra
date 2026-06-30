import { SpecStub } from '@/shared/components/SpecStub'

// Owner management (§8 /admin/owners). Metadata on properties (Guardrail #1).
export function Owners() {
  return (
    <SpecStub
      title="Owner Management"
      specRef="§4.3 / Guardrail #1"
      planned={[
        'List and manage owners (owner:manage)',
        'owner_type: reit / pe_fund / independent / other',
        'Auto display code; owners are property metadata only',
      ]}
    />
  )
}
