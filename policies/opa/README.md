# OPA Policies (Rego)

Authorization policies as code. Evaluated by Open Policy Agent (OPA) on every request the IAP forwards.

> The starter `access.rego` is intentionally **default-deny**. Real policy logic lands in **Phase 5**.

## Files

| File | Purpose |
|---|---|
| `access.rego` | Main policy — allow/deny + step-up signals |
| `access_test.rego` | Conftest unit tests |
| `data.json` | Static reference data (e.g., VPN/Tor ASN list, sensitive paths) |

## Run locally

```bash
# Evaluate a hand-crafted input against the bundle
docker exec -i continuous-guard-opa-1 opa eval \
    --data /policies \
    --input - \
    'data.continuousguard.access.allow' < input.json

# Run the conftest test suite
make scan-policy
```

## Design principles

1. **Default deny.** `default allow := false`.
2. **Decisions are pure functions of input.** No side effects, no clock reads, no network calls — pass everything in via `input`.
3. **Every deny carries a reason** for the audit log (`deny["reason"]`).
4. **Rules map to controls.** Each rule comments the NIST 800-207 tenet and HIPAA control it supports.

## Map of rules to controls (filled in Phase 5)

| Rule | NIST 800-207 Tenet | HIPAA Control |
|---|---|---|
| Authenticated subject required | #6 | §164.312(d) |
| Role-based path restriction | #4 | §164.312(a)(1) |
| Sensitive endpoints require step-up | #4, #6 | §164.312(d) |
| Risk score gating | #4 | §164.312(a)(1) |
