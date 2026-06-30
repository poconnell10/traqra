import { z } from 'zod'

/**
 * Zod schemas for the event system (§7).
 *
 * Every event written through dispatch_event() should validate against one of
 * these before publishing. `event_outbox` is append-only and dispatch_event is
 * its SOLE write path (Guardrail #5).
 */

export const EVENT_TYPES = [
  'property.created',
  'property.status_changed',
  'property.archived',
  'task.status_changed',
  'task.completed',
  'task.blocked',
  'integrity_validation.passed',
  'integrity_validation.failed',
  'ttv.event_overdue',
  'ttv.event_escalated',
  'ttv.event_completed',
  'ttv.score_updated',
  'ttv.blocker_flagged',
  'ttv.senior_escalation',
  'user.invited',
  'user.joined',
] as const

export const eventTypeSchema = z.enum(EVENT_TYPES)
export type EventType = z.infer<typeof eventTypeSchema>

const propertyRef = z.object({ property_id: z.string().uuid() })

export const eventPayloadSchemas = {
  'property.created': propertyRef.extend({ code: z.string(), name: z.string() }),
  'property.status_changed': propertyRef.extend({
    from: z.string(),
    to: z.string(),
  }),
  'property.archived': propertyRef,
  'task.status_changed': propertyRef.extend({
    task_key: z.string(),
    from: z.string(),
    to: z.string(),
  }),
  'task.completed': propertyRef.extend({ task_key: z.string() }),
  'task.blocked': propertyRef.extend({ task_key: z.string(), reason: z.string().nullable() }),
  'integrity_validation.passed': propertyRef,
  'integrity_validation.failed': propertyRef,
  'ttv.event_overdue': propertyRef.extend({ event_id: z.string().uuid() }),
  'ttv.event_escalated': propertyRef.extend({ event_id: z.string().uuid() }),
  'ttv.event_completed': propertyRef.extend({ event_id: z.string().uuid() }),
  'ttv.score_updated': propertyRef.extend({ overall: z.number() }),
  'ttv.blocker_flagged': propertyRef.extend({ event_id: z.string().uuid(), m: z.number() }),
  'ttv.senior_escalation': propertyRef.extend({ event_id: z.string().uuid(), m: z.number() }),
  'user.invited': z.object({ email: z.string().email(), invitation_id: z.string().uuid() }),
  'user.joined': z.object({ user_id: z.string().uuid() }),
} satisfies Record<EventType, z.ZodTypeAny>

export type EventPayload<T extends EventType> = z.infer<(typeof eventPayloadSchemas)[T]>
