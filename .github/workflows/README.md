# GitHub Actions Workflows

CI/CD for ContinuousGuard. Designed to be the **DevSecOps showcase** of this project.

> Workflow YAMLs land in **Phase 7**.

## Planned workflows

| Workflow | Trigger | Purpose |
|---|---|---|
| `ci.yml` | every PR / push | Lint, test, scan (Checkov, gitleaks, conftest, Trivy) |
| `policy-test.yml` | PRs touching `policies/**` | Conftest unit tests for Rego |
| `deploy.yml` | push to `main` | OIDC → Azure → `terraform apply` → image push → Container Apps revision update |
| `image.yml` | push to `apps/**` | Build + push container images to ACR (signed, SBOM-attached) |

## Why this is the DevSecOps showcase

1. **Zero long-lived cloud credentials.** No `AZURE_CLIENT_SECRET` in GitHub secrets. We use [Azure Workload Identity Federation](https://learn.microsoft.com/en-us/entra/workload-id/workload-identity-federation) so Actions exchanges its short-lived OIDC token for Azure access at job time.
2. **Policy-as-code is tested.** Rego policies are unit tested with conftest in CI; bad policy fails the PR.
3. **IaC is scanned.** Checkov runs on every Terraform change — misconfigurations block merge.
4. **Containers are scanned.** Trivy fails the build on critical CVEs.
5. **Secrets cannot leak.** Gitleaks runs both as a pre-commit hook locally and as a CI gate.
6. **Branch protection + environments.** `main` is protected; `production` deployment is gated by approval.

## Secrets that *do* live in GitHub

Only non-sensitive references — no actual secrets:

| Secret name | Purpose |
|---|---|
| `AZURE_CLIENT_ID` | App registration ID (public-ish identifier) |
| `AZURE_TENANT_ID` | Tenant ID (public-ish identifier) |
| `AZURE_SUBSCRIPTION_ID` | Subscription ID |

The actual access token is generated per-job by the OIDC dance. Secrets like the Postgres password, Keycloak admin password, etc. live in Azure Key Vault and are read at container-runtime via Managed Identity — not by GitHub.
