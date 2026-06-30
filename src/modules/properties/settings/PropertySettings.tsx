import { SpecStub } from '@/shared/components/SpecStub'

// Property Settings (§8 /properties/:id/settings). Surfaces salesforce_id and
// ingauge_id editing (required for activation, §12) plus core property fields.
export function PropertySettings() {
  return (
    <SpecStub
      title="Property Settings"
      specRef="§9.2 / §12 (External IDs and activation)"
      planned={[
        'Edit core property fields (property:update)',
        'Set Salesforce ID and IN-Gauge ID — both required before activation',
        'Warn that activation is blocked until prov_activation_readiness is complete and both IDs set',
        'Reassign Tech Owner / CSC / GM (property_contacts)',
      ]}
    />
  )
}
