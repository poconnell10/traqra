/**
 * Revploy design tokens — TypeScript mirror of the CSS variables in index.css (§3).
 *
 * GUARDRAIL #6: Semantic color usage is mandatory. Reference these tokens (or the
 * Tailwind classes that map to them) rather than hard-coding hex values, so the
 * palette stays single-sourced and every color keeps its defined meaning.
 */

export const brandColors = {
  navy: '#0d1f3c',
  navyLight: '#1a3254',
  gold: '#f5a623',
  goldLight: '#fdf0d5',
  white: '#ffffff',
  gray50: '#f4f6f9',
  gray100: '#e8ecf2',
  gray400: '#9aa3b2',
  gray700: '#374151',
  gray900: '#111827',
} as const

export const semanticColors = {
  success: '#16a34a', // Complete / healthy
  warning: '#d97706', // At risk / attention
  danger: '#dc2626', // Critical / failure
  info: '#2563eb', // Informational
  muted: '#9aa3b2', // Inactive / not started
} as const

export type SemanticColor = keyof typeof semanticColors

/** Maps a lifecycle task status to its semantic color (§9.3). */
export const taskStatusColor: Record<string, SemanticColor> = {
  not_started: 'muted',
  in_progress: 'info',
  complete: 'success',
  blocked: 'warning',
}

/** Maps a risk level to its semantic color (§4.7.10). */
export const riskColor: Record<string, SemanticColor> = {
  low: 'success',
  medium: 'info',
  high: 'warning',
  critical: 'danger',
}

/**
 * Maps a TTV percentage to a semantic color band (§4.7.6 score interpretation).
 *   85–100% on track · 50–85% steady · 0–50% at risk · <0% critical
 */
export function ttvColor(score: number | null): SemanticColor {
  if (score === null) return 'muted'
  if (score < 0) return 'danger'
  if (score < 50) return 'warning'
  if (score < 85) return 'info'
  return 'success'
}
