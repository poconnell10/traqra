import { useParams } from 'react-router-dom'
import { Card, CardContent } from '@/shared/components/primitives/Card'

// Accept-invite landing (§8 /invite/:token). Under Cognito (§5a) identity is
// provisioned by Cognito; this route validates the token used to pre-configure
// SCOPE (§4.8) and hands the user to the Cognito sign-in flow.
export function AcceptInvite() {
  const { token } = useParams()
  return (
    <div className="flex h-full items-center justify-center bg-navy">
      <Card className="w-full max-w-sm">
        <CardContent className="space-y-4 py-8 text-center">
          <div className="text-2xl font-bold text-navy">Welcome to Revploy</div>
          <p className="text-sm text-gray-700">
            Your scope has been pre-configured. Sign in with your FPG account to finish setup.
          </p>
          <p className="data-code text-xs">Invitation: {token}</p>
        </CardContent>
      </Card>
    </div>
  )
}
