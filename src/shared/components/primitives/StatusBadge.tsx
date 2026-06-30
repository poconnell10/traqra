import { Badge } from './Badge'
import { taskStatusColor, riskColor, ttvColor } from '@/shared/lib/tokens'
import type { TaskStatus, RiskLevel } from '@/shared/types/database'

const TASK_LABELS: Record<TaskStatus, string> = {
  not_started: 'Not started',
  in_progress: 'In progress',
  complete: 'Complete',
  blocked: 'Blocked',
}

/** Task status badge — semantic colors per §9.3. */
export function TaskStatusBadge({ status }: { status: TaskStatus }) {
  return <Badge color={taskStatusColor[status]}>{TASK_LABELS[status]}</Badge>
}

/** Risk badge — derived from TTV (§4.7.10). */
export function RiskBadge({ risk }: { risk: RiskLevel }) {
  return <Badge color={riskColor[risk]}>{risk[0].toUpperCase() + risk.slice(1)}</Badge>
}

/**
 * TTV score badge. Empty category → 'N/A' (§4.7.9). Color band per §4.7.6.
 */
export function TtvBadge({ score }: { score: number | null }) {
  return <Badge color={ttvColor(score)}>{score === null ? 'N/A' : `${score}%`}</Badge>
}
