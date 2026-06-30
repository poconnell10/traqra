import { SpecStub } from '@/shared/components/SpecStub'

// Brand management (§8 /admin/brands). Brands are metadata on properties, never a
// first-class operational entity (Guardrail #1).
export function Brands() {
  return (
    <SpecStub
      title="Brand Management"
      specRef="§4.3 / Guardrail #1"
      planned={[
        'List and manage brands (brand:manage)',
        'Auto display code (BRD-####)',
        'Brands are property metadata only — no operational features keyed on brand',
      ]}
    />
  )
}
