# AGENTS.md

Public Kubernetes desired state (`apps/`, `platform/`, `cluster/`) and hand-applied infrastructure (`infrastructure/`, `terraform/`; new cluster bootstrap: `cluster/bootstrap/argocd/README.md`).
Run `mise run validate` to enforce schemas, Conftest (`policies/`), Kyverno (`platform/kyverno-policies/`), Argo CD health checks (`tests/argocd-health/`), Terraform, Ansible, zizmor, and gitleaks.
Traps: `app.yaml` lists replace ApplicationSet template lists; Argo CD hydrates `main` to `environments/prod-next/<path>` only on commits touching that directory (`argocd.argoproj.io/hydrate: hard` forces re-hydration); removing `app.yaml` orphans the live Application.
Boundaries: never commit secret values, Terraform state, runbooks, or user data; never merge `Promote <path>` (`environments/prod`) PRs unless asked; ask before merging major updates or stateful/control-plane/networking/storage/auth changes.
Changes: Conventional Commits scoped to app or tool, rebase merge only, and `npx renovate --platform=local --dry-run=extract` for new pins.
