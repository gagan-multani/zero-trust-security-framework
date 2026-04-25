SHELL := /bin/bash
COMPOSE ?= docker compose

.DEFAULT_GOAL := help

# ---- Local stack lifecycle ---------------------------------------------------

.PHONY: up
up: ## Start local infra (Keycloak, Postgres, Redis, OPA)
	$(COMPOSE) up -d
	@echo ""
	@echo "Stack starting. Useful URLs:"
	@echo "  Keycloak admin : http://localhost:8080  (admin / admin)"
	@echo "  OPA REST API   : http://localhost:8181"
	@echo ""
	@echo "Tail logs with: make logs"

.PHONY: down
down: ## Stop containers (preserve volumes)
	$(COMPOSE) down

.PHONY: clean
clean: ## Stop containers AND remove volumes (full reset)
	$(COMPOSE) down -v --remove-orphans

.PHONY: restart
restart: down up ## Restart the stack

.PHONY: logs
logs: ## Tail logs from all services
	$(COMPOSE) logs -f

.PHONY: ps
ps: ## Show running services
	$(COMPOSE) ps

# ---- Phase-gated profiles ----------------------------------------------------
# As later phases land, more services activate via docker-compose profiles.

.PHONY: up-phase2
up-phase2: ## Start infra + Pomerium IAP (Phase 2)
	$(COMPOSE) --profile phase2 up -d

.PHONY: up-phase3
up-phase3: ## Start infra + Pomerium + Risk Evaluator + EHR (Phase 3+)
	$(COMPOSE) --profile phase2 --profile phase3 up -d

# ---- Quality gates -----------------------------------------------------------

.PHONY: test
test: ## Run all unit tests (apps + policies)
	@echo "(placeholder — wired up in Phase 1+)"

.PHONY: scan
scan: scan-secrets scan-iac scan-policy ## Run all security scanners

.PHONY: scan-secrets
scan-secrets: ## Scan repo for leaked secrets (gitleaks)
	@command -v gitleaks >/dev/null 2>&1 || { echo "gitleaks not installed — see https://github.com/gitleaks/gitleaks"; exit 1; }
	gitleaks detect --no-git --redact -v

.PHONY: scan-iac
scan-iac: ## Scan Terraform with Checkov
	@command -v checkov >/dev/null 2>&1 || { echo "checkov not installed — pipx install checkov"; exit 1; }
	checkov -d infra/terraform --quiet --compact || true

.PHONY: scan-policy
scan-policy: ## Test Rego policies with conftest
	@command -v conftest >/dev/null 2>&1 || { echo "conftest not installed — see https://www.conftest.dev/"; exit 1; }
	conftest verify --policy policies/opa

# ---- Utilities ---------------------------------------------------------------

.PHONY: env
env: ## Create .env from .env.example if missing
	@test -f .env || (cp .env.example .env && echo "Created .env from .env.example")

.PHONY: help
help: ## Show this help
	@grep -E '^[a-zA-Z0-9_-]+:.*?## .*$$' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-18s\033[0m %s\n", $$1, $$2}'
