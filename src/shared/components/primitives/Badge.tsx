import { cn } from '@/shared/lib/utils'
import { semanticColors, type SemanticColor } from '@/shared/lib/tokens'

/**
 * Status badge (§3.4): pill shape, semantic color background at 15% opacity,
 * semantic color text. GUARDRAIL #6 — `color` must be a semantic role, never
 * a decorative choice.
 */
export function Badge({
  color,
  children,
  className,
}: {
  color: SemanticColor
  children: React.ReactNode
  className?: string
}) {
  const hex = semanticColors[color]
  return (
    <span
      className={cn(
        'inline-flex items-center rounded-full px-2.5 py-0.5 text-xs font-medium',
        className,
      )}
      style={{ backgroundColor: `${hex}26`, color: hex }} // 0x26 ≈ 15% alpha
    >
      {children}
    </span>
  )
}
