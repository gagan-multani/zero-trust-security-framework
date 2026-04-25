# ContinuousGuard — Zero Trust Continuous Access Evaluation Platform

A cloud-native Zero Trust framework that continuously re-evaluates the risk of every authenticated session against a HIPAA-regulated mock Electronic Health Records (EHR) application — and **revokes access mid-session** when risk crosses a threshold.

Built end-to-end with Infrastructure-as-Code, Policy-as-Code, and a secure CI/CD pipeline using GitHub Actions OIDC federation to Azure — no long-lived secrets anywhere in the pipeline.

<!-- TODO: replace OWNER/REPO once pushed to GitHub -->
<!--
![CI](https://github.com/OWNER/REPO/actions/workflows/ci.yml/badge.svg)
![Deploy](https://github.com/OWNER/REPO/actions/workflows/deploy.yml/badge.svg)
-->
![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)
![Built with: Terraform](https://img.shields.io/badge/IaC-Terraform-7B42BC?logo=terraform)
![Cloud: Azure](https://img.shields.io/badge/cloud-Azure-0078D4?logo=microsoftazure)
![Identity: Keycloak](https://img.shields.io/badge/identity-Keycloak-blue?logo=keycloak)
![Policy: OPA](https://img.shields.io/badge/policy-OPA-7D4698?logo=openpolicyagent)

---

## Why this project exists

Most "Zero Trust" implementations are really just *strong login*. They authenticate the user once at the front door and then trust the session indefinitely. That isn't Zero Trust — that's perimeter security with extra steps.

True Zero Trust requires **continuous verification**: the same session that was safe a minute ago might be hostile *now* if the user's IP changed countries, their device fell out of compliance, or their behavior just turned anomalous.

This project implements that idea, based on:

- **NIST SP 800-207** — *Zero Trust Architecture*
- **OpenID CAEP / Shared Signals Framework** — the emerging standard for cross-domain real-time access revocation
- **HIPAA Security Rule** §164.312 — Access Control, Audit Controls, Person/Entity Authentication

…for a healthcare use case where the regulatory and human cost of getting access wrong is enormous.

## Architecture

```mermaid
flowchart LR
    User([User<br/>Doctor / Admin])

    subgraph identity[Identity Plane]
        IdP[Keycloak<br/>OIDC + TOTP MFA]
    end

    subgraph enforcement[Enforcement Plane]
        IAP[Pomerium<br/>Identity-Aware Proxy<br/>PEP]
        OPA[OPA<br/>Policy Engine<br/>PE]
    end

    subgraph eval[Continuous Evaluation Plane]
        Risk[Risk Evaluator<br/>FastAPI + Redis<br/>PA]
        Geo[(GeoLite2<br/>IP Intel)]
    end

    subgraph apps[Resource Plane]
        EHR[Mock EHR App<br/>FastAPI]
    end

    subgraph obs[Observability / CDM]
        Logs[Azure Log Analytics<br/>+ Application Insights]
    end

    User -->|1. Login + MFA| IdP
    User -->|2. Authenticated request| IAP
    IAP -->|3. Authorize| OPA
    IAP -->|4. Risk check| Risk
    Risk -->|5. Enrich IP| Geo
    Risk -.->|6. CAEP signal:<br/>revoke / step-up| IAP
    IAP -->|7. Forward / deny| EHR
    IAP --> Logs
    Risk --> Logs
    EHR --> Logs
```

### Components mapped to NIST SP 800-207

| Component | NIST 800-207 Role | Implementation |
|---|---|---|
| **Subject** | The user requesting access | Doctor / Admin (mock users in Keycloak) |
| **Policy Enforcement Point (PEP)** | Enforces the access decision | Pomerium |
| **Policy Engine (PE)** | Decides allow/deny | Open Policy Agent (Rego policies) |
| **Policy Administrator (PA)** | Communicates the decision; runs continuous risk eval | Custom Risk Evaluator service |
| **Continuous Diagnostics & Mitigation (CDM)** | Telemetry and posture | Azure Log Analytics + Application Insights |
| **ID Management** | Authenticates subjects | Keycloak (OIDC + TOTP MFA) |
| **Threat Intelligence** | External risk signals | MaxMind GeoLite2, abuse-IP feeds |

See [`docs/nist-800-207-mapping.md`](./docs/nist-800-207-mapping.md) for the full mapping.

## Live demo scenarios

1. **Impossible travel** — Doctor logs in from Lucerne. Four minutes later, an API call from the same session arrives from Lugano — across the Alps, in a different language region. The 200+ km jump in 4 minutes is physically impossible. Risk Evaluator flags the velocity, emits a CAEP `session-revoked` signal, and Pomerium terminates the session within seconds.
2. **Bulk exfiltration** — Doctor reads 200+ patient records in 30 seconds. Behavioral threshold tripped → session frozen, audit alert fired to SOC.
3. **Step-up authentication** — Doctor accesses `/admin/export`. Even though the session is valid, the policy demands a fresh MFA challenge before allowing the action.

Walkthrough: [`docs/demo-script.md`](./docs/demo-script.md).

## Tech stack

| Layer | Tool | Why |
|---|---|---|
| Identity Provider | Keycloak (OIDC + TOTP) | Open source, full-featured, self-hosted control |
| Identity-Aware Proxy | Pomerium | Best-in-class OSS ZTNA with native CAEP support |
| Policy Engine | Open Policy Agent (Rego) | Industry-standard policy-as-code |
| Risk Evaluator | Python FastAPI + Redis | Custom continuous-risk scoring service |
| Mock EHR | Python FastAPI | The protected resource |
| IP Intelligence | MaxMind GeoLite2 | Geo + ASN enrichment |
| Cloud | Microsoft Azure | Container Apps + Log Analytics + Key Vault |
| IaC | Terraform | Standard, scannable with Checkov |
| CI/CD | GitHub Actions + Azure OIDC | **No long-lived cloud credentials** |
| Security scanners | Checkov · conftest · gitleaks · Trivy | IaC, policy, secret, and container scanning |

## Quick start (local)

```bash
# 1. Clone
git clone https://github.com/OWNER/REPO.git continuous-guard
cd continuous-guard

# 2. Copy env template (no secrets in this file — local-dev defaults only)
cp .env.example .env

# 3. Bring up the local stack (Keycloak, Postgres, Redis, OPA)
make up

# 4. Tail logs
make logs

# 5. Tear down (and wipe volumes)
make clean
```

After `make up`, services are reachable at:

| Service | URL |
|---|---|
| Keycloak admin console | http://localhost:8080 (admin / admin) |
| OPA REST API | http://localhost:8181 |
| Mock EHR (Phase 1+) | http://localhost:8000 |
| Risk Evaluator (Phase 3+) | http://localhost:8001 |
| Pomerium (Phase 2+) | https://localhost:8443 |

> Local-dev credentials are intentionally weak and **only** apply to ephemeral containers on your machine. Cloud deployments source secrets from Azure Key Vault — there are no static credentials anywhere in the GitHub Actions pipeline.

## Project structure

```
.
├── README.md                  # You are here
├── Makefile                   # Common dev tasks
├── docker-compose.yml         # Full local stack
├── .env.example               # Local-dev environment template
├── docs/                      # Architecture, compliance, threat model
│   ├── architecture.md
│   ├── nist-800-207-mapping.md
│   ├── hipaa-mapping.md
│   ├── threat-model.md
│   └── demo-script.md
├── apps/
│   ├── ehr/                   # Mock EHR FastAPI app
│   ├── risk-evaluator/        # Continuous risk service
│   └── attack-sim/            # Demo / attack simulation scripts
├── policies/opa/              # Rego policies + conftest tests
├── proxy/pomerium/            # IAP config
├── keycloak/                  # Realm export + setup
├── infra/terraform/           # Azure IaC
└── .github/workflows/         # CI / deploy / policy-test pipelines
```

## Roadmap

This project is delivered in 11 phases over a ~2-week window. Status is tracked in commits and on the project board.

| Phase | Deliverable |
|---|---|
| 0 | ✅ Repo scaffold, docker-compose, docs skeleton |
| 1 | Keycloak realm + Mock EHR app |
| 2 | Pomerium IAP + end-to-end OIDC login |
| 3 | Risk Evaluator + Redis session store |
| 4 | Three demo scenarios with mid-session revocation |
| 5 | OPA Rego policies + conftest tests |
| 6 | Terraform for Azure |
| 7 | GitHub Actions CI/CD with Azure OIDC federation |
| 8 | Full Azure deployment |
| 9 | NIST 800-207 + HIPAA mapping + STRIDE threat model |
| 10 | Attack simulation script + recorded demo |
| 11 | Final report + reproducibility test |

## Compliance & standards mapping

- [`docs/nist-800-207-mapping.md`](./docs/nist-800-207-mapping.md) — Component-by-component NIST Zero Trust Architecture mapping
- [`docs/hipaa-mapping.md`](./docs/hipaa-mapping.md) — HIPAA Security Rule §164.312 control matrix
- [`docs/threat-model.md`](./docs/threat-model.md) — Lightweight STRIDE threat model

## Security posture of this repository

- No long-lived cloud credentials anywhere — GitHub Actions uses **OIDC federation** to Azure
- Every push is scanned by **gitleaks** (secrets), **Checkov** (Terraform), **conftest** (Rego policy tests), and **Trivy** (container images)
- Container images run as **non-root** with minimal base images
- Branch protection requires green CI before merge

## License

MIT — see [LICENSE](./LICENSE).

## Author

Final-submission project for a cybersecurity program. Designed to demonstrate Zero Trust architecture, DevSecOps engineering, and regulatory-grade compliance thinking in one cohesive system.
