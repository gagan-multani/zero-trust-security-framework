# Keycloak — Identity Provider

The NIST 800-207 **Subject** authentication source. Issues OIDC tokens to Pomerium and enforces TOTP MFA on all human accounts.

> Realm export and bootstrap config land in **Phase 1**.

## Layout

```
keycloak/
├── README.md              # You are here
└── import/
    └── realm-export.json  # Imported on container start (Phase 1)
```

## Realm design (planned)

| Item | Value |
|---|---|
| Realm name | `continuousguard` |
| OIDC client ID | `pomerium` |
| Client type | Confidential, standard flow |
| Required actions on login | TOTP configured + Update Password (first login) |
| Roles | `doctor`, `admin`, `auditor` |
| Test users | `doctor.alice`, `doctor.bob`, `admin.charlie`, `auditor.dee` |

## Production hardening (cloud)

- `start-dev` mode is **only** for local. Cloud runs `start --optimized` with a real hostname.
- Admin user lives in Azure Entra ID, federated in (Phase 9 stretch goal).
- Database password and OIDC client secret pulled from Key Vault via Container Apps managed identity.
