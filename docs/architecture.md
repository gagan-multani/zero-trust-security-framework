# Architecture

> Status: Living document. Updated each phase.

## Goals

1. **Verify explicitly** — every request authenticated and authorized, regardless of network location.
2. **Least privilege** — sessions get the minimum access required, time-bound and scope-bound.
3. **Assume breach** — every session is suspicious; risk is re-evaluated continuously, not just at login.

## Logical architecture

```mermaid
flowchart LR
    User([User])

    subgraph identity[Identity Plane]
        IdP[Keycloak]
    end

    subgraph enforcement[Enforcement Plane]
        IAP[Pomerium PEP]
        OPA[OPA PE]
    end

    subgraph eval[Continuous Eval]
        Risk[Risk Evaluator PA]
        Geo[(GeoLite2)]
    end

    subgraph apps[Resource Plane]
        EHR[Mock EHR]
    end

    subgraph obs[Observability / CDM]
        Logs[Log Analytics]
    end

    User --> IdP
    User --> IAP
    IAP --> OPA
    IAP --> Risk
    Risk --> Geo
    Risk -.->|CAEP signal| IAP
    IAP --> EHR
    IAP & Risk & EHR --> Logs
```

## Request lifecycle (happy path)

1. User hits `https://ehr.example.com/patients/123`.
2. Pomerium (PEP) intercepts. No session → redirect to Keycloak for OIDC login.
3. User authenticates with username + password + TOTP.
4. Keycloak returns ID/access tokens; Pomerium establishes session.
5. Pomerium asks OPA: *"Can this subject perform this action on this resource?"* OPA returns allow/deny based on Rego policy.
6. Pomerium asks Risk Evaluator: *"What's the current risk score for this session?"* Risk Evaluator enriches the request (geo, ASN, time-of-day, behavioral counters) and returns a score + recommendation (allow / step-up / deny).
7. If allow → request is forwarded to the EHR app. If step-up → fresh MFA challenge. If deny → 403 + audit event.

## Request lifecycle (revocation path)

1. Risk Evaluator detects an anomaly (impossible travel, bulk download, posture change).
2. Risk Evaluator pushes a CAEP `session-revoked` Shared Signal to Pomerium's webhook endpoint.
3. Pomerium invalidates the session and returns 401 on the next request.
4. Audit event is logged with the trigger reason and signal payload.

## Continuous risk evaluation model

The Risk Evaluator computes a per-session risk score on every request:

| Signal | Type | Weight (illustrative) |
|---|---|---|
| Geo distance from previous request | Velocity | High if > impossible-travel threshold |
| ASN reputation (datacenter / VPN / Tor) | Static | Medium |
| Time-of-day vs. user's normal pattern | Behavioral | Low |
| Sensitive endpoint access rate | Behavioral | High |
| Bulk read rate (records/sec) | Behavioral | Critical |
| Device posture (managed vs. unmanaged claim) | Static | High |

Score thresholds:
- **0–30** → allow
- **31–70** → step-up MFA
- **71–100** → deny + revoke session

Thresholds and weights are externalized to OPA, so they're versioned in Git and tested in CI.

## Deployment topology (Azure)

```mermaid
flowchart TB
    subgraph rg[Resource Group: continuous-guard-rg]
        subgraph cae[Container Apps Environment]
            kcApp[Keycloak Container App]
            pomApp[Pomerium Container App]
            ehrApp[EHR Container App]
            riskApp[Risk Evaluator Container App]
        end
        acr[(Container Registry)]
        kv[Key Vault]
        law[Log Analytics Workspace]
        ai[App Insights]
        pgsql[(Postgres Flexible Server)]
        redis[(Azure Cache for Redis)]
    end

    cae --> acr
    kcApp --> pgsql
    riskApp --> redis
    cae --> kv
    cae --> law
    law --> ai
```

> **Note (cost):** For the Azure free trial, we run Postgres and Redis as containers inside Container Apps instead of using managed services. The IaC has both options behind a `var.use_managed_data_services` toggle.

## Trust boundaries

1. **Internet ↔ Pomerium** — TLS termination, request inspection.
2. **Pomerium ↔ Apps** — internal mTLS via the Container Apps environment.
3. **Apps ↔ Data stores** — managed identity + private endpoints (cloud only).
4. **Anything ↔ Key Vault** — Container Apps managed identity, RBAC-scoped to specific secrets.

## Non-goals (explicitly out of scope)

- Building a real EHR system (we ship a mock).
- ML-based behavioral analytics (rule-based for v1).
- Multi-region failover.
- Hardware FIDO2 keys (TOTP only, due to time).
- Production-grade Keycloak hardening (we use `start-dev` for local; cloud uses production mode but with self-signed certs).
