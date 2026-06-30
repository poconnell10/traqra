// events-dispatcher — Supabase Edge Function (Deno).
// Cron-fired every 60 seconds (§7). Drains unprocessed rows from event_outbox
// and fans them out, then stamps processed_at.
//
// event_outbox is append-only and written ONLY by dispatch_event() (Guardrail #5).
// This processor never inserts into it — it only reads and marks processed.
//
// Deploy:
//   supabase functions deploy events-dispatcher
//   supabase functions schedule create events-dispatcher --cron "* * * * *"

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const SUPABASE_URL = Deno.env.get('SUPABASE_URL')!
const SERVICE_ROLE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
const BATCH_SIZE = 100

const admin = createClient(SUPABASE_URL, SERVICE_ROLE_KEY, {
  auth: { persistSession: false },
})

/**
 * Fan-out hook. In v1 this logs the event; wire real subscribers (webhooks,
 * notifications, IN-Gauge/Salesforce side effects) here. The §7 fan-out target
 * `event_subscriptions` is a future table — keep this side-effect-only.
 */
async function fanOut(event: { id: string; event_type: string; payload: unknown }) {
  console.log(`[events-dispatcher] ${event.event_type}`, JSON.stringify(event.payload))
}

Deno.serve(async () => {
  const { data: events, error } = await admin
    .from('event_outbox')
    .select('id, event_type, payload')
    .is('processed_at', null)
    .order('created_at', { ascending: true })
    .limit(BATCH_SIZE)

  if (error) {
    console.error('[events-dispatcher] read failed', error)
    return new Response(JSON.stringify({ ok: false, error: error.message }), { status: 500 })
  }

  let processed = 0
  for (const event of events ?? []) {
    try {
      await fanOut(event)
      await admin
        .from('event_outbox')
        .update({ processed_at: new Date().toISOString() })
        .eq('id', event.id)
      processed++
    } catch (err) {
      // Leave processed_at null so the next run retries this event.
      console.error(`[events-dispatcher] fan-out failed for ${event.id}`, err)
    }
  }

  return new Response(JSON.stringify({ ok: true, processed }), {
    headers: { 'content-type': 'application/json' },
  })
})
