import { SpecStub } from '@/shared/components/SpecStub'

// Create property (§8 /properties/new). On insert the DB seeds 20 tasks, sets
// phase_current='data', dispatches property.created, and writes a system journal
// entry (§12, migration 013).
export function CreateProperty() {
  return (
    <SpecStub
      title="New Property"
      specRef="§9.2 / §12 (Property creation)"
      planned={[
        'React Hook Form + Zod form: name, brand, owner, region, room_count, country, city, timezone, start_date',
        'Insert via RLS-governed Supabase call (property:create) — DB auto-generates code (PRP-####)',
        'On success: 20 lifecycle tasks seeded, phase_current set to data, property.created dispatched',
        'Redirect to the new Property Detail page',
      ]}
    />
  )
}
