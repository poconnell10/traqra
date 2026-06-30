import { supabase } from '@/shared/lib/supabase'
import { eventPayloadSchemas, type EventType, type EventPayload } from './schemas'

/**
 * Publish an event via the `dispatch_event` RPC (§7).
 *
 * GUARDRAIL #5: dispatch_event is the SOLE write path to event_outbox. The client
 * never inserts into that table directly — it calls this SECURITY DEFINER RPC.
 * Most events are also emitted by database triggers (§13 migration 013); use this
 * helper for events that originate from an explicit client action.
 */
export async function publishEvent<T extends EventType>(
  type: T,
  payload: EventPayload<T>,
): Promise<void> {
  // Validate before crossing the wire so malformed payloads fail fast in dev.
  const parsed = eventPayloadSchemas[type].parse(payload)

  const { error } = await supabase.rpc('dispatch_event', {
    event_type: type,
    payload: parsed,
  })
  if (error) {
    console.error(`[events] dispatch_event(${type}) failed`, error)
    throw error
  }
}
