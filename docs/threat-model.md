# Threat Model — Lightweight STRIDE

> Status: Skeleton — completed in Phase 9.

Scope: the ContinuousGuard system as described in [`architecture.md`](./architecture.md). Mock EHR data only — no real PHI ever.

## Assets

| # | Asset | Sensitivity |
|---|---|---|
| A1 | Mock patient records (ePHI surrogate) | High (treated as if real) |
| A2 | User credentials (passwords, TOTP seeds) | High |
| A3 | Session tokens (Keycloak access/ID tokens) | High |
| A4 | Audit log stream | Medium |
| A5 | Rego policies | Medium (their integrity gates everything) |
| A6 | Risk Evaluator scoring logic | Medium |
| A7 | Cloud infrastructure (Container Apps, Key Vault) | Critical |

## Trust boundaries

1. Internet ↔ Pomerium (PEP)
2. Pomerium ↔ Internal services
3. Internal services ↔ Data stores
4. Operator ↔ CI/CD ↔ Cloud
5. Operator ↔ Keycloak admin console

## Adversaries

| # | Actor | Motivation | Capability |
|---|---|---|---|
| T1 | External unauthenticated attacker | Steal ePHI, ransomware | High (network-level, phishing) |
| T2 | Authenticated low-privilege user (rogue doctor account) | Bulk exfiltrate ePHI | Medium (valid creds) |
| T3 | Compromised contractor device (post-MFA) | Lateral movement | Medium |
| T4 | Malicious insider with admin rights | Disable controls | High |
| T5 | Compromised CI/CD pipeline | Deploy backdoored code | High |

## STRIDE analysis (skeleton — to be expanded)

| Threat | Asset(s) | STRIDE | Existing Control(s) | Residual Risk | Mitigation Plan |
|---|---|---|---|---|---|
| Stolen password without MFA | A2, A3 | Spoofing | TOTP MFA enforced in Keycloak | Low (TOTP can be phished) | Document FIDO2 upgrade path |
| Session token replay from new geography | A3 | Spoofing | Risk Evaluator impossible-travel rule → revoke | Low | Tighten travel velocity threshold |
| Bulk download of records | A1 | Information Disclosure | Risk Evaluator behavioral threshold → freeze session | Low–Medium | DLP-style content inspection (out of scope v1) |
| Tampered Rego policy in repo | A5 | Tampering | Branch protection + conftest tests + signed commits | Low | Add Sigstore policy bundle signing (future) |
| Compromised CI runner stealing Azure creds | A7 | Elevation of Privilege | OIDC federation = no static creds; least-privilege role | Low | Restrict subject claim to specific branch/env |
| Audit log gaps during outage | A4 | Repudiation | Container Apps stdout buffered + Log Analytics retention | Medium | Document log-loss scenarios |
| Risk Evaluator DoS | A1 (via fail-open) | DoS / EoP | Default-deny on Risk Evaluator timeout | Low | Document the policy explicitly |
| Operator with Keycloak admin pwd | A2 | EoP | Local admin only in dev; cloud admin via Entra ID + JIT (planned) | Medium | Move to Entra ID federation in Phase 9 |

## Default-deny posture

When in doubt, deny:

- OPA: `default allow := false`
- Pomerium: missing or invalid session → 401
- Risk Evaluator timeout/error → treated as high-risk by Pomerium (deny)
- Missing geo data → assumes worst-case (penalize but don't block alone)

## Open questions / gaps

(To be filled in Phase 9.)
