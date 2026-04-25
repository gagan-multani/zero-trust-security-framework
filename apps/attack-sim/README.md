# Attack Simulation Scripts

Small Python scripts that drive the live demo and double as integration tests for the three signature scenarios.

> Lands in **Phase 4** (alongside the scenarios) and **Phase 10** (polished for the demo).

## Planned scripts

| Script | Scenario | Description |
|---|---|---|
| `seed.py` | — | Populates the EHR app with 250 mock patient records (Faker-generated, **no real PHI**) |
| `impossible_travel.py` | Scenario 1 | Replays a captured session token from a fake Lugano IP shortly after the original Lucerne login (~200 km across the Alps, impossible in 4 minutes) |
| `bulk_exfil.py` | Scenario 2 | Logs in as `doctor.alice` and reads patient records in a tight loop until throttled / revoked |
| `step_up_admin.py` | Scenario 3 | Authenticates, then hits `/admin/export` and walks the step-up MFA flow |
| `posture_downgrade.py` | Bonus | Pushes a fake device-posture downgrade signal to the Risk Evaluator's `/v1/signal` endpoint |

## Safety

- Every script targets `localhost` or the dev tenant only — there are guardrails to refuse running against any host that doesn't match `localhost`, `127.0.0.1`, or a known Azure dev FQDN.
- Synthetic data only. The seeder uses `Faker` and seeds names/SSNs that are obviously fake (e.g., area codes 555).
