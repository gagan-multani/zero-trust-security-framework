# NIST SP 800-207 — Zero Trust Architecture Mapping

> Status: Skeleton — completed in Phase 9.

This document maps each component of ContinuousGuard to the canonical Zero Trust Architecture defined in [NIST SP 800-207](https://csrc.nist.gov/publications/detail/sp/800-207/final).

## Core ZTA logical components

| NIST 800-207 Term | Purpose | ContinuousGuard Implementation | Evidence |
|---|---|---|---|
| **Subject** | The entity (user / service) requesting access | Mock doctors and admins in Keycloak realm | `keycloak/import/realm-export.json` |
| **Enterprise Resource** | The protected asset | Mock EHR FastAPI application (patient records, lab results, admin export) | `apps/ehr/` |
| **Policy Decision Point (PDP)** | Logical container for PE + PA | OPA + Risk Evaluator working in concert | `policies/opa/`, `apps/risk-evaluator/` |
| **Policy Engine (PE)** | Decides whether to grant access | Open Policy Agent evaluating Rego policies | `policies/opa/access.rego` |
| **Policy Administrator (PA)** | Communicates the decision to the PEP; coordinates session lifecycle and revocation | Risk Evaluator service emitting CAEP signals | `apps/risk-evaluator/main.py` |
| **Policy Enforcement Point (PEP)** | Enables, monitors, terminates sessions | Pomerium identity-aware proxy | `proxy/pomerium/config.yaml` |

## Supporting data sources (the "outer ring")

| NIST 800-207 Term | ContinuousGuard Implementation |
|---|---|
| Continuous Diagnostics & Mitigation (CDM) system | Azure Log Analytics + Application Insights ingestion of every PEP / PA / PE decision |
| Industry compliance system | HIPAA Security Rule control matrix (`docs/hipaa-mapping.md`) |
| Threat intelligence feeds | MaxMind GeoLite2 (geo + ASN), AbuseIPDB-style ingestion (planned) |
| Network and system activity logs | Container Apps stdout → Log Analytics workspace |
| Data access policies | Versioned Rego policies in `policies/opa/` (tested in CI) |
| Enterprise PKI | Azure Container Apps internal mTLS |
| ID management system | Keycloak with TOTP MFA |
| SIEM system | Azure Log Analytics with KQL queries for security events |

## Deployment variations (Section 3 of NIST 800-207)

ContinuousGuard implements a hybrid of two NIST deployment models:

1. **§3.1.1 Device Agent / Gateway-Based Deployment** — the Pomerium proxy acts as the resource gateway.
2. **§3.1.2 Enclave-Based Deployment** — the EHR application sits inside a private network segment reachable only via the gateway.

Future work could extend toward **§3.1.4 Resource Portal-Based Deployment** by exposing per-resource portals.

## Tenets (Section 2 of NIST 800-207)

| # | Tenet | How ContinuousGuard satisfies it |
|---|---|---|
| 1 | All data sources and computing services are considered resources | Every request to the EHR app is mediated by the PEP |
| 2 | All communication is secured regardless of network location | TLS at the edge; mTLS internally (cloud) |
| 3 | Access is granted on a per-session basis | Session-bound tokens; no long-lived bearer access |
| 4 | Access is determined by dynamic policy | Risk score recomputed every request, policy is data-driven |
| 5 | The enterprise monitors integrity and security of all assets | Container image scans (Trivy) + posture claims in JWT |
| 6 | Authentication and authorization are dynamic and strictly enforced before access | OIDC + TOTP at login; per-request OPA + Risk Evaluator decisions |
| 7 | The enterprise collects as much information as possible to improve security posture | Structured JSON audit log of every decision, every signal, every action |

## Threats explicitly addressed (Section 5)

To be filled in Phase 9 once the threat model is finalized. Targeted threats include:

- ZTA decision process subversion
- Stolen credentials / insider threat
- Visibility on the network
- Storage of system and network information
- Reliance on proprietary data formats / solutions
- Use of non-person entities (NPE) in ZTA administration

## Gaps and honest limitations

(To be authored in Phase 9.)
