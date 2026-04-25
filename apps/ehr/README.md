# Mock EHR App

A deliberately small FastAPI application that stands in for an Electronic Health Records system. It exposes patient records, lab results, and a sensitive `/admin/export` endpoint.

> Lands in **Phase 1**. Until then this folder is intentionally empty.

## Planned endpoints

| Method | Path | Role required | Notes |
|---|---|---|---|
| GET | `/healthz` | none | Liveness |
| GET | `/patients` | doctor | Paginated list |
| GET | `/patients/{id}` | doctor | Single record (the bulk-exfil scenario reads this in a tight loop) |
| GET | `/labs/{patient_id}` | doctor | Lab results |
| POST | `/admin/export` | admin | Forces step-up MFA via Pomerium |

## Identity

The app trusts the `X-Forwarded-User`, `X-Forwarded-Email`, and `X-Forwarded-Groups` headers injected by Pomerium. It never speaks to Keycloak directly — that's the whole point of the IAP pattern.

## Running

```bash
# Local stand-alone
uvicorn main:app --reload --port 8000

# As part of the stack (Phase 3+)
make up-phase3
```
