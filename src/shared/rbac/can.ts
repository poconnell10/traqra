import { supabase } from '@/shared/lib/supabase'

/**
 * RBAC client wrapper around the `has_permission` RPC (§6).
 *
 * This is a convenience check for UI gating only. The database remains the
 * authority: every write goes through an RLS-governed path (Guardrail #4), and
 * RLS policies call has_permission() / get_user_role() server-side. Never treat
 * a `true` here as authorization on its own.
 */
export type PermissionKey =
  | 'property:create'
  | 'property:read'
  | 'property:update'
  | 'property:archive'
  | 'task:read'
  | 'task:update_status'
  | 'task:assign'
  | 'journal:read'
  | 'journal:write'
  | 'journal:delete_own'
  | 'journal:delete_any'
  | 'user:invite'
  | 'user:read'
  | 'user:deactivate'
  | 'brand:manage'
  | 'owner:manage'
  | 'region:manage'

/**
 * Returns whether the current user holds `permission` (optionally scoped to a
 * property). Mirrors `has_permission(user_id, permission_key, property_id)`.
 */
export async function can(permission: PermissionKey, propertyId?: string): Promise<boolean> {
  const { data: userData } = await supabase.auth.getUser()
  const userId = userData.user?.id
  if (!userId) return false

  const { data, error } = await supabase.rpc('has_permission', {
    user_id: userId,
    permission_key: permission,
    property_id: propertyId ?? null,
  })
  if (error) {
    console.error('[rbac] has_permission failed', error)
    return false
  }
  return data === true
}

/** Returns the current user's role name via `get_user_role` (§6). */
export async function currentRole(): Promise<string | null> {
  const { data: userData } = await supabase.auth.getUser()
  const userId = userData.user?.id
  if (!userId) return null

  const { data, error } = await supabase.rpc('get_user_role', { user_id: userId })
  if (error) {
    console.error('[rbac] get_user_role failed', error)
    return null
  }
  return (data as string) ?? null
}
