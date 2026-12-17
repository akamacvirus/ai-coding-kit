---
paths:
  - "src/app/api/**"
  - ".env*"
  - "supabase/**"
  - "next.config.*"
  - "src/proxy.ts"
---

# Security Rules

## Secrets Management
- NEVER commit secrets, API keys, or credentials to git
- Use `.env.local` for local development (already in .gitignore)
- Use `NEXT_PUBLIC_` prefix ONLY for values safe to expose in browser
- The service_role key must NEVER end up in `NEXT_PUBLIC_SUPABASE_ANON_KEY` — the browser error "Forbidden: secret API key in browser" means exactly this mix-up
- Never read/cat/grep the contents of `.env*` files; infer configuration indirectly (missing-var errors, `.env.local.example`)
- Document all required env vars in `.env.local.example` with dummy values

## Input Validation
- Validate ALL user input on the server side with Zod
- Never trust client-side validation alone
- Sanitize data before database insertion

## Authentication
- Always verify authentication before processing API requests
- Use Supabase RLS as a second line of defense
- Implement rate limiting on authentication endpoints

## Security Headers
- X-Frame-Options: DENY
- X-Content-Type-Options: nosniff
- Referrer-Policy: origin-when-cross-origin
- Strict-Transport-Security with includeSubDomains

## Code Review Triggers
- Any changes to RLS policies require explicit user approval
- Im `/autopilot` wird diese Freigabe gesammelt vor dem Deploy eingeholt: Änderungen, die Spec und Tech Design vorsehen, baut der Lauf lokal und listet sie unter „Zur Freigabe vor dem Deploy"; Änderungen darüber hinaus sind ein Haltepunkt. `/deploy` bricht ab, solange diese Liste nicht bestätigt ist
- Any changes to authentication flow require explicit user approval
- Any changes to route protection in `src/proxy.ts` (`PROTECTED_PREFIXES`, public-route allowlist) require explicit user approval
- Any new environment variables must be documented in .env.local.example
