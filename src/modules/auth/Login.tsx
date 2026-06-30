import { Button } from '@/shared/components/primitives/Button'
import { Card, CardContent } from '@/shared/components/primitives/Card'

// Sign in via AWS Cognito (§5a). Cognito is the identity provider; the hosted UI
// or Amplify Auth issues the JWT that Supabase validates against the Cognito JWKS.
export function Login() {
  function signIn() {
    const domain = import.meta.env.VITE_COGNITO_DOMAIN
    const clientId = import.meta.env.VITE_COGNITO_CLIENT_ID
    const redirect = encodeURIComponent(window.location.origin)
    // Redirect to the Cognito Hosted UI authorization endpoint.
    window.location.href =
      `${domain}/oauth2/authorize?client_id=${clientId}&response_type=code&scope=openid+email+profile&redirect_uri=${redirect}`
  }

  return (
    <div className="flex h-full items-center justify-center bg-navy">
      <Card className="w-full max-w-sm">
        <CardContent className="space-y-6 py-8 text-center">
          <div>
            <div className="text-2xl font-bold text-navy">Revploy</div>
            <p className="mt-1 text-sm text-gray-400">FPG internal operations platform</p>
          </div>
          <Button className="w-full" onClick={signIn}>
            Sign in with FPG SSO
          </Button>
          <p className="text-xs text-gray-400">
            Access is managed via AWS Cognito group membership.
          </p>
        </CardContent>
      </Card>
    </div>
  )
}
