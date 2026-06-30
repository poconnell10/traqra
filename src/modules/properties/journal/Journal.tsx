import { SpecStub } from '@/shared/components/SpecStub'

// Journal (§9.4). User notes + system events, single-level threading, reactions,
// soft-delete tombstones, and filters.
export function Journal() {
  return (
    <SpecStub
      title="Journal"
      specRef="§9.4 (Journal)"
      planned={[
        'Composer: markdown-light body, customer-visible toggle, file attachments',
        'User notes and system events visually differentiated',
        'Single-level replies (max depth 1, enforced by trigger in migration 008)',
        'Emoji reactions per entry',
        'Soft delete: tombstone if it has live replies, otherwise removed from view',
        'Filters: entry type, customer-visible, author, date range',
      ]}
    />
  )
}
