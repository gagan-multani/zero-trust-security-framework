# Pomerium — Identity-Aware Proxy

Pomerium acts as the NIST 800-207 **Policy Enforcement Point (PEP)**. Every request to a protected resource passes through it. It:

- Terminates TLS at the edge
- Authenticates users via Keycloak (OIDC)
- Asks OPA for an authorization decision
- Asks the Risk Evaluator for a risk decision
- Enforces step-up MFA when required
- Revokes sessions in real time on incoming CAEP signals

> Lands in **Phase 2**. The full `config.yaml` will arrive then.

## Why Pomerium

- Open source and self-hostable
- First-class support for external authorization (works cleanly with OPA)
- Native CAEP / Shared Signals integration for revocation
- Per-route policy without writing custom proxy code

## Local TLS

For local dev we use Pomerium's auto-generated self-signed certs. Browsers will warn — accept the warning or use `curl -k`. In Azure, TLS comes from Container Apps' managed certificates.
