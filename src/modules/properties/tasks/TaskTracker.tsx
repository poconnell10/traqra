import { SpecStub } from '@/shared/components/SpecStub'

// Task Tracker (§9.3). Three phase sections with phase TTV header badges, gate
// locks, and role-gated status updates. Gates are enforced server-side by the
// three triggers (migration 006); the UI mirrors them with lock icons/tooltips.
export function TaskTracker() {
  return (
    <SpecStub
      title="Task Tracker"
      specRef="§9.3 (Task Tracker)"
      planned={[
        'Three sections — Data / Configuration / Provisioning — with per-phase TTV badge header',
        'Per-task row: status badge, assignee, due date, completed by/at, blocked reason',
        'Configuration locked (lock icon + tooltip) until data_integrity_validation is complete',
        'Provisioning locked until ALL Configuration tasks are complete',
        'prov_ingauge_tenant auto_with_override; prov_salesforce_link inline salesforce_id entry',
        'prov_activation_readiness admin-only sign-off, blocked if either external ID is null',
        'Status updates via task:update_status (role-gated) — trigger rejects gate violations',
      ]}
    />
  )
}
