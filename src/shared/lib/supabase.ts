import { createClient } from '@supabase/supabase-js'

/**
 * Supabase JS v2 client (Stack §2 — no Prisma/Drizzle).
 *
 * All writes go through RLS-governed paths (Guardrail #4). The client carries the
 * Cognito-issued JWT (§5a): Supabase validates it against the Cognito JWKS, and
 * RLS policies read the role from user_role_assignments via get_user_role().
 */
const url = import.meta.env.VITE_SUPABASE_URL
const anonKey = import.meta.env.VITE_SUPABASE_ANON_KEY

if (!url || !anonKey) {
  // Fail loud in dev rather than make confusing unauthenticated calls.
  console.warn(
    '[revploy] VITE_SUPABASE_URL / VITE_SUPABASE_ANON_KEY are not set. Copy .env.example to .env.local.',
  )
}

// Untyped client: the schema is hand-authored (src/shared/types/database.ts) and
// queries cast their results to those domain types. Swap in `createClient<Database>`
// once generated types are wired up (see README).
export const supabase = createClient(url ?? '', anonKey ?? '', {
  auth: {
    persistSession: true,
    autoRefreshToken: true,
    detectSessionInUrl: true,
  },
})
