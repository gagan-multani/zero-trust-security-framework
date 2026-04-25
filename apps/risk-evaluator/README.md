# Risk Evaluator

The continuous-evaluation brain of ContinuousGuard. Acts as the NIST 800-207 **Policy Administrator (PA)** — coordinating session lifecycle, scoring per-request risk, and emitting CAEP-style revocation signals when thresholds are crossed.

> Lands in **Phase 3**. Until then this folder is intentionally empty.

## Responsibilities

1. Maintain a per-session state in Redis (last seen IP, geo, ASN, sensitive-action counters, request rate).
2. On every check, enrich the request with GeoLite2 (geo + ASN).
3. Compute a numeric risk score (0–100) using rules sourced from OPA.
4. Return one of: `allow`, `step_up`, `deny` — with the reason.
5. When state transitions to `deny`, push a **CAEP `session-revoked`** Shared Signal to Pomerium's webhook → real-time session termination.

## API surface (planned)

| Method | Path | Purpose |
|---|---|---|
| POST | `/v1/evaluate` | Per-request risk evaluation (called by Pomerium ext-authz) |
| POST | `/v1/signal` | Receive external signals (e.g., device-posture downgrade webhook) |
| GET | `/healthz` | Liveness |
| GET | `/metrics` | Prometheus-format metrics |

## Risk signals (v1)

| Signal | Detection | Score impact |
|---|---|---|
| Impossible travel | `haversine(prev_geo, curr_geo) / time_delta > 1000 km/h` | +80 (deny) |
| Suspicious ASN | ASN matches known VPN/Tor/datacenter list | +30 |
| Sensitive endpoint pattern | hits on `/admin/*` without recent step-up | +50 (step_up) |
| Bulk read | > N record reads / sec, sustained | +90 (deny) |
| Off-hours access | request outside the user's profile window | +15 |
| Unmanaged device claim | JWT lacks `device_compliant=true` | +25 |

Thresholds: `<31` allow, `31–70` step_up, `>70` deny.

## Why custom code (vs. an off-the-shelf product)

This is the project's signature contribution. Off-the-shelf ZTNA products treat continuous evaluation as a black box. By writing it ourselves we can:

- Show the exact algorithm in code that's testable in CI
- Map each rule to a HIPAA / NIST control
- Export the audit log in a format the SIEM can correlate
