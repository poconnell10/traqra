import { useQuery } from '@tanstack/react-query'
import { supabase } from '@/shared/lib/supabase'
import type { RiskLevel } from '@/shared/types/database'

export interface PropertyTtv {
  data: number | null
  configuration: number | null
  provisioning: number | null
  overall: number | null
  risk: RiskLevel
}

/**
 * Loads all four phase-scoped TTV scores plus derived risk for a property
 * (§4.7.10). Computed via RPC and cached by React Query (DL-RS-008).
 */
export function usePropertyTtv(propertyId: string | undefined) {
  return useQuery({
    queryKey: ['ttv', propertyId],
    enabled: !!propertyId,
    queryFn: async (): Promise<PropertyTtv> => {
      const args = { property_id: propertyId! }
      const [d, c, pv, o, r] = await Promise.all([
        supabase.rpc('get_ttv_data', args),
        supabase.rpc('get_ttv_configuration', args),
        supabase.rpc('get_ttv_provisioning', args),
        supabase.rpc('get_ttv_overall', args),
        supabase.rpc('get_risk_from_ttv', args),
      ])
      return {
        data: numOrNull(d.data),
        configuration: numOrNull(c.data),
        provisioning: numOrNull(pv.data),
        overall: numOrNull(o.data),
        risk: (r.data as RiskLevel) ?? 'low',
      }
    },
  })
}

function numOrNull(v: unknown): number | null {
  return v === null || v === undefined ? null : Number(v)
}
