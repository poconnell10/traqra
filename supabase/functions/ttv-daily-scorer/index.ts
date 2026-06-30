// ttv-daily-scorer — Supabase Edge Function (Deno).
// Scheduled ONCE PER DAY (§4.7.8, DL-RS-012). Implements the master sequence:
//   1. Resolve states (dependency-aware)
//   2. Accrue d_bank for OVERDUE events (day-over-day growth of convex penalty)
//   3. Score every event
//   4. Roll up category + overall scores
//   5/6. Evaluate notifications, fire only on level change (de-dup via last_notice)
//   7. Persist d_bank and last_notice per event
//
// d_bank is the ONLY field this engine writes back (§4.7.4). State and M are
// recomputed fresh on every run and never stored.
//
// Deploy:
//   supabase functions deploy ttv-daily-scorer
//   supabase functions schedule create ttv-daily-scorer --cron "0 6 * * *"

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const admin = createClient(
  Deno.env.get('SUPABASE_URL')!,
  Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
  { auth: { persistSession: false } },
)

type Params = Record<string, number>
type Event = {
  id: string
  property_id: string
  window_days: number
  t_start: string | null
  t_done: string | null
  t_meet: string | null
  no_contact: boolean
  escalated: boolean
  dependency_id: string | null
  d_bank: number
  last_notice: string | null
}

const DAY = 86_400_000
function daysBetween(a: string, b: string): number {
  return Math.floor((Date.parse(a) - Date.parse(b)) / DAY)
}

/** Convex overdue penalty magnitude (positive) for a given overrun (§4.7.4). */
function convexMagnitude(overrun: number, e: number, s: number): number {
  if (overrun <= 0) return 0
  return Math.pow(overrun, e) * s
}

type State =
  | 'NOT_SCHEDULED' | 'BLOCKED' | 'ESCALATED'
  | 'COMPLETE_ON_TIME' | 'COMPLETE_LATE'
  | 'OVERDUE' | 'IN_PROGRESS' | 'IN_PROGRESS_NO_MEETING'

function resolveState(ev: Event, today: string, depDone: boolean, g: number): State {
  if (!ev.t_start || daysBetween(ev.t_start, today) > 0) return 'NOT_SCHEDULED'
  if (ev.dependency_id && !depDone) return 'BLOCKED'
  if (ev.no_contact || ev.escalated) return 'ESCALATED'
  if (ev.t_done) {
    const l = daysBetween(ev.t_done, ev.t_start)
    return l <= ev.window_days ? 'COMPLETE_ON_TIME' : 'COMPLETE_LATE'
  }
  const delta = daysBetween(today, ev.t_start)
  if (delta > ev.window_days * (1 + g)) return 'OVERDUE'
  return ev.t_meet ? 'IN_PROGRESS' : 'IN_PROGRESS_NO_MEETING'
}

/** Notification level (date-driven), §4.7.7. */
function noticeLevel(ev: Event, state: State, today: string, aAppr: number, aFinal: number): string {
  if (state === 'COMPLETE_ON_TIME' || state === 'COMPLETE_LATE') return 'NONE'
  if (state === 'OVERDUE') return 'OVERDUE_ACTION'
  if (state === 'ESCALATED') return 'ESCALATION_ACTIVE'
  if (state === 'BLOCKED') return 'WAITING_DEPENDENCY'
  if (ev.t_start) {
    const tDue = daysBetween(
      new Date(Date.parse(ev.t_start) + ev.window_days * DAY).toISOString().slice(0, 10),
      today,
    )
    const remaining = tDue / ev.window_days
    if (remaining <= aFinal) return 'FINAL_STRETCH'
    if (remaining <= aAppr) return 'APPROACHING'
  }
  return 'ON_TRACK'
}

Deno.serve(async () => {
  const today = new Date().toISOString().slice(0, 10)

  const { data: paramRows } = await admin.from('ttv_parameters').select('key, value')
  const p: Params = Object.fromEntries((paramRows ?? []).map((r) => [r.key, Number(r.value)]))

  const { data: events, error } = await admin.from('ttv_events').select('*')
  if (error) {
    console.error('[ttv-daily-scorer] read failed', error)
    return new Response(JSON.stringify({ ok: false }), { status: 500 })
  }

  const byId = new Map<string, Event>((events ?? []).map((e) => [e.id, e as Event]))
  const touchedProperties = new Set<string>()
  let banked = 0
  let notified = 0

  for (const ev of (events ?? []) as Event[]) {
    const depDone = ev.dependency_id ? !!byId.get(ev.dependency_id)?.t_done : true
    const state = resolveState(ev, today, depDone, p.g)

    // --- Step 2: accrue d_bank for OVERDUE (ESCALATED/BLOCKED never accrue) ---
    if (state === 'OVERDUE' && ev.t_start) {
      const delta = daysBetween(today, ev.t_start)
      const overrunToday = (delta - ev.window_days) / ev.window_days
      const overrunYesterday = (delta - 1 - ev.window_days) / ev.window_days
      const mToday = convexMagnitude(overrunToday, p.e, p.s)
      const mYesterday = convexMagnitude(overrunYesterday, p.e, p.s) // 0 on first overdue day
      const increment = Math.max(0, mToday - mYesterday)
      if (increment > 0) {
        const newBank = Number(ev.d_bank) + increment
        await admin.from('ttv_events').update({ d_bank: newBank }).eq('id', ev.id)
        banked++
        touchedProperties.add(ev.property_id)
      }
    }

    // --- Steps 5/6: notification level change (de-dup via last_notice) ---
    const level = noticeLevel(ev, state, today, p.a_appr, p.a_final)
    if (level !== ev.last_notice) {
      await admin.from('ttv_events').update({ last_notice: level }).eq('id', ev.id)
      notified++
      // (Wire real push/in-app delivery here per §4.7.7 recipient matrix.)
      if (state === 'OVERDUE') {
        await admin.rpc('dispatch_event', {
          event_type: 'ttv.event_overdue',
          payload: { property_id: ev.property_id, event_id: ev.id },
        })
      } else if (state === 'ESCALATED') {
        await admin.rpc('dispatch_event', {
          event_type: 'ttv.event_escalated',
          payload: { property_id: ev.property_id, event_id: ev.id },
        })
      }
    }
    touchedProperties.add(ev.property_id)
  }

  // --- Steps 3/4: roll-ups are computed by the RPCs; emit score_updated ---
  for (const propertyId of touchedProperties) {
    const { data: overall } = await admin.rpc('get_ttv_overall', { property_id: propertyId })
    await admin.rpc('dispatch_event', {
      event_type: 'ttv.score_updated',
      payload: { property_id: propertyId, overall: Number(overall ?? 0) },
    })
  }

  return new Response(JSON.stringify({ ok: true, banked, notified, properties: touchedProperties.size }), {
    headers: { 'content-type': 'application/json' },
  })
})
