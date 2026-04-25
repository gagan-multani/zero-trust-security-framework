# Terraform — Azure Infrastructure

Infrastructure-as-Code for the cloud deployment. Every resource ContinuousGuard needs in Azure is defined here.

> Lands in **Phase 6**. Until then this folder is intentionally minimal.

## Resources (planned)

| Resource | Purpose |
|---|---|
| `azurerm_resource_group` | Top-level container |
| `azurerm_log_analytics_workspace` | Audit + telemetry sink |
| `azurerm_application_insights` | APM |
| `azurerm_container_registry` | Private image registry |
| `azurerm_container_app_environment` | Container Apps host |
| `azurerm_container_app` × 4 | Keycloak, Pomerium, EHR, Risk Evaluator |
| `azurerm_key_vault` | Secrets store |
| `azurerm_user_assigned_identity` | Managed identity for Container Apps |
| `azurerm_role_assignment` × N | Least-privilege RBAC |
| `azurerm_federated_identity_credential` | OIDC trust for GitHub Actions |

## Identity model

- **Workload identity:** Each Container App has its own User-Assigned Managed Identity, granted *only* the Key Vault secrets it needs.
- **CI/CD identity:** GitHub Actions authenticates to Azure via OIDC federation — no client secret in GitHub secrets. The federated credential is scoped to one repository, one branch (or environment), and one service principal with the smallest possible role.

## Backend

State is stored in an Azure Storage account configured separately (chicken-and-egg bootstrap problem). The `bootstrap/` subfolder will contain a one-time CLI script that creates the state RG/SA, then `terraform init` uses it.

## Cost guardrails (free trial fits)

- Container Apps **scale-to-zero** with `min_replicas = 0`
- Postgres + Redis run **inside** Container Apps, not as managed services (toggleable later)
- Log Analytics retention set to 30 days
- Container Registry uses the `Basic` SKU
- All non-essential features disabled (no premium networking, no private endpoints in dev)

## Files (Phase 6)

```
infra/terraform/
├── main.tf
├── variables.tf
├── outputs.tf
├── providers.tf
├── network.tf
├── identity.tf
├── container-apps.tf
├── observability.tf
├── secrets.tf
└── bootstrap/
    └── create-state-backend.sh
```
