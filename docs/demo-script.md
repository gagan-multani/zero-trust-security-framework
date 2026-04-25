# Live Demo Script

> Status: Skeleton — finalized in Phase 10. Used during the viva / final presentation.

Total target runtime: **8–10 minutes**.

## Pre-flight (do once, before recording)

1. `make clean && make up-phase3` — start full stack from scratch
2. Wait for `make ps` to show all services healthy
3. Run `apps/attack-sim/seed.py` — creates 250 mock patient records
4. Open three browser tabs:
   - Pomerium proxy (https://localhost:8443) — *user perspective*
   - Keycloak admin console (http://localhost:8080) — *identity admin perspective*
   - Log Analytics / `make logs` — *security operator perspective*

## Scene 1 — Happy path login (90 sec)

1. Open the EHR app via Pomerium → automatic OIDC redirect to Keycloak.
2. Log in as `doctor.alice` with password + TOTP.
3. Land on the patient list. Open patient #42, show the record.
4. Highlight in the audit log: `decision=allow risk=12 user=doctor.alice geo=Lucerne,CH asn=AS3303-Swisscom`.

**Talking point:** *"At login, we authenticated. But Zero Trust isn't done — it's just begun."*

## Scene 2 — Impossible travel detection (90 sec)

1. In a separate terminal: `python apps/attack-sim/impossible_travel.py --token <session-token>` — replays the same session from a Lugano IP using a forged X-Forwarded-For header.
2. Within 5 seconds: the original browser tab loses access (401).
3. Show audit log: `signal=session-revoked reason=impossible-travel from=Lucerne,CH to=Lugano,CH delta=4m23s distance=205km velocity=>>impossible`.
4. Show Pomerium log entry confirming session terminated mid-flight.

**Talking point:** *"Same valid token. Same authenticated user. Same country, even — but a 200 km jump across the Alps in 4 minutes is physically impossible. The Risk Evaluator caught it on velocity, not on borders. The session is killed without waiting for the next login."*

## Scene 3 — Bulk exfiltration (90 sec)

1. Re-login as `doctor.alice`.
2. Run `python apps/attack-sim/bulk_exfil.py` — pulls 200 patient records in 30 seconds.
3. After ~120 records: session frozen with HTTP 429, audit alert fires.
4. Show the policy bundle in OPA that triggered this.

**Talking point:** *"Behavioral signals catch what credential checks miss. This is the difference between 'is this user logged in?' and 'is this user behaving like themselves?'"*

## Scene 4 — Step-up authentication (60 sec)

1. As `doctor.alice` (after re-login), navigate to `/admin/export`.
2. Even with a valid session, Pomerium prompts for a fresh TOTP.
3. Submit TOTP. Access granted, audit logged.

**Talking point:** *"Sensitive actions get sensitive verification. The principle of dynamic, context-aware policy in action."*

## Scene 5 — DevSecOps walk-through (90 sec)

1. Open GitHub Actions tab — show:
   - **No** stored Azure secrets in repo settings
   - The OIDC federation block in `deploy.yml`
   - A green run with Checkov / gitleaks / conftest / Trivy gates
2. Open `policies/opa/access_test.rego` — show policy unit tests running in CI.

**Talking point:** *"Security is a code change, not a ticket. Policies are tested. Infrastructure is scanned. Cloud credentials don't exist outside ephemeral OIDC tokens."*

## Scene 6 — Compliance closing (60 sec)

1. Open `docs/nist-800-207-mapping.md` — point to the component table.
2. Open `docs/hipaa-mapping.md` — point to §164.312(d) and the continuous re-verification implementation.

**Talking point:** *"Every component maps to a NIST 800-207 building block. Every technical safeguard maps to a HIPAA control. This isn't security theater — it's auditable, traceable, and defensible."*

## Recording checklist

- [ ] Terminal font ≥ 16pt
- [ ] Browser zoom 110%
- [ ] Microphone audio level test
- [ ] Stack reset before recording
- [ ] Clock visible on screen for the 4-minute travel demo
- [ ] No real personal data, no real cloud creds visible
