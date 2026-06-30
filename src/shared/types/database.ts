/**
 * Hand-authored domain types mirroring the Supabase schema (supabase/migrations).
 *
 * NOTE: This is a curated subset, not generated output. Once the schema is applied
 * you can regenerate the full `Database` type with:
 *   supabase gen types typescript --project-id <id> > src/shared/types/database.gen.ts
 * and re-export it here. Keep the hand-written enums below as the source of truth
 * for closed sets (Guardrail #7).
 */

// --- Closed enums (amendment required to change; Guardrails #7, #10) ---
export type LifecycleState = 'onboarding' | 'activated' | 'archived'
export type Phase = 'data' | 'configuration' | 'provisioning'
export type TaskStatus = 'not_started' | 'in_progress' | 'complete' | 'blocked'
export type RoleName = 'admin' | 'manager' | 'engineer' | 'operations' | 'viewer'
export type ScopeType = 'global' | 'region' | 'property'
export type CompletionMode = 'manual_signoff' | 'auto' | 'auto_with_override'
export type ContactRole = 'tech_owner' | 'csc' | 'gm' | 'other'
export type EntryType = 'user_note' | 'system_event'
export type RiskLevel = 'low' | 'medium' | 'high' | 'critical'

export type TtvCategory =
  | 'kickoff_calls'
  | 'products_revenue'
  | 'front_desk_sop'
  | 'ingauge_config'
  | 'elearning'
  | 'administrative'
  | 'data'
  | 'infrastructure_integration'

// --- Row shapes ---
export interface Property {
  id: string
  code: string
  name: string
  lifecycle_state: LifecycleState
  phase_current: Phase | null
  salesforce_id: string | null
  ingauge_id: string | null
  region_id: string | null
  brand_id: string | null
  owner_id: string | null
  billing_entity_id: string | null
  room_count: number | null
  country: string | null
  city: string | null
  timezone: string | null
  start_date: string | null
  activation_date: string | null
  archived_at: string | null
  created_at: string
  updated_at: string
}

export interface LifecycleTaskDefinition {
  id: string
  task_key: string
  phase: Phase
  display_name: string
  description: string | null
  required_role: RoleName
  is_phase_gate: boolean
  completion_mode: CompletionMode
  order_index: number
  timeframe_days: number | null
  created_at: string
}

export interface PropertyLifecycleTask {
  id: string
  property_id: string
  task_definition_id: string
  status: TaskStatus
  assigned_to: string | null
  completed_by: string | null
  completed_at: string | null
  due_date: string | null
  blocked_reason: string | null
  notes: string | null
  created_at: string
  updated_at: string
}

export interface JournalEntry {
  id: string
  code: string | null
  property_id: string
  author_id: string | null
  parent_id: string | null
  entry_type: EntryType
  body: string
  customer_visible: boolean
  system_template: string | null
  deleted_at: string | null
  created_at: string
  updated_at: string
}

export interface TtvEvent {
  id: string
  property_id: string
  category: TtvCategory
  phase: Phase
  priority: number
  window_days: number
  t_start: string | null
  t_due: string | null
  t_done: string | null
  t_meet: string | null
  no_contact: boolean
  escalated: boolean
  dependency_id: string | null
  d_bank: number
  last_notice: string | null
  notes: string | null
  created_at: string
  updated_at: string
}

/**
 * Minimal `Database` interface so the typed client compiles. Replace the body with
 * generated types when the schema is live; the curated enums above remain canonical.
 */
export interface Database {
  public: {
    Tables: Record<string, { Row: Record<string, unknown>; Insert: Record<string, unknown>; Update: Record<string, unknown> }>
    Functions: Record<string, { Args: Record<string, unknown>; Returns: unknown }>
  }
}
