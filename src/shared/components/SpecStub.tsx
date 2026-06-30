import { Page } from '@/layouts/AppLayout'
import { Card, CardContent } from '@/shared/components/primitives/Card'

/**
 * Scaffold placeholder for modules not yet implemented. Documents the governing
 * spec section and the planned surface so the build stays honest about what ships
 * (Guardrail #2 — no partially-governed functionality is presented as done).
 */
export function SpecStub({
  title,
  specRef,
  planned,
}: {
  title: string
  specRef: string
  planned: string[]
}) {
  return (
    <Page title={title}>
      <Card>
        <CardContent>
          <p className="text-sm text-gray-400">
            Scaffolded — implementation pending. Spec reference: <strong>{specRef}</strong>.
          </p>
          <ul className="mt-4 list-disc space-y-1 pl-5 text-sm text-gray-700">
            {planned.map((item) => (
              <li key={item}>{item}</li>
            ))}
          </ul>
        </CardContent>
      </Card>
    </Page>
  )
}
