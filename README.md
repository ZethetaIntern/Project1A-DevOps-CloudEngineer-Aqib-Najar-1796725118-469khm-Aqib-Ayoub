# NovaPay Digital Bank — Zero-Downtime CI/CD Pipeline with Compliance Gates

> **Built by Aqib Ayoub Najar** · Track: DevOps & Cloud Engineer

## Executive summary (≈220 words)
NovaPay deploys fortnightly by manual SSH, recovers from incidents in 4.5 hours, has no automated compliance scanning and 17 open RBI non-conformances. This repository delivers a design for an eight-stage, GitOps-driven pipeline that takes a signed commit to 100% production traffic in about 98 minutes (design estimate), with SAST, dependency/container scanning, SBOMs, image signing, DAST and policy-as-code gates that block rather than advise. Releases use blue-green or statistically analysed canaries (Welch t-test, chi-squared, 95% confidence) with three categories of automated rollback, the fastest in under 60 seconds and independent of the deploy path. Database changes follow expand-contract with a throttled 100M-row backfill, ending 2 AM maintenance windows. Nine compliance gates map to the RBI Master Direction and PCI-DSS v4.0, enforce segregation of duties, and write hash-chained records to an immutable store. Runbooks, an incident playbook, DORA dashboards, a simulated Friday 5 PM incident, and a 20-slide Technology Risk Committee deck complete the package. Python canary/blackout scripts (`5/5` and `9/9`), OPA Rego policies (`4/4`), `terraform validate`, `helm lint`, `trivy config`, and Grafana dashboard imports are executed and verified locally (see `evidence/screenshots/`); live multi-AZ EKS/ArgoCD cluster deployment is pending cloud provisioning.

## Table of contents
| # | Deliverable | Link |
|---|---|---|
| 1 | Pipeline architecture (8 stages) | [architecture.md](docs/01-pipeline-architecture/architecture.md) · [stage details](docs/01-pipeline-architecture/stage-details/) |
| 2 | Blue-green + canary | [deployment-strategies.md](docs/02-deployment-strategies/deployment-strategies.md) |
| 3 | Compliance gates | [compliance-gates.md](docs/03-compliance-gates/compliance-gates.md) |
| 4 | Zero-downtime DB migration | [database-migration.md](docs/04-database-migration/database-migration.md) |
| 5 | Environment promotion | [environment-promotion.md](docs/05-environment-promotion/environment-promotion.md) |
| 6 | Rollback specification | [rollback-specification.md](docs/06-rollback-specification/rollback-specification.md) |
| 7 | Runbook + playbook | [deployment-runbook](runbooks/deployment-runbook.md) · [incident-playbook](runbooks/incident-playbook.md) |
| 8 | Observability / DORA | [observability.md](docs/08-observability/observability.md) · [dashboards](dashboards/) |
| — | Case-study designs | [case-study-designs.md](docs/case-study-designs.md) |
| — | Incident simulation | [incident-simulation.md](evidence/incident-simulation.md) · [post-mortem](evidence/post-mortem.md) |
| — | TRC deck (20 slides) | [trc-presentation.pdf](evidence/trc-presentation.pdf) |
| — | Complete report (PDF) | [NovaPay_Complete_Submission_Report.pdf](evidence/NovaPay_Complete_Submission_Report.pdf) |
| — | Errata (3 deliberate errors) | [ERRATA.md](ERRATA.md) |
| — | Self-assessment / reflections | [self-assessment](evidence/self-assessment.md) · [reflections](evidence/reflections.md) |

## Architecture
![Pipeline](docs/01-pipeline-architecture/diagrams/pipeline-architecture.png)

## Navigation guide
- `pipeline/.github/workflows/` GitHub Actions (CI, CD, reusable SAST) · `pipeline/helm/` chart (Istio blue/green/canary) · `pipeline/terraform/` · `pipeline/argocd/` · `pipeline/policies/` OPA Rego + Kyverno · `pipeline/scripts/` canary analysis, fleet check, rollback, window check, backfill.
- Tests: `python3 pipeline/scripts/test_canary_analysis.py`, `python3 pipeline/scripts/test_deployment_window.py`; results in `evidence/test-results/`.
- Validated locally (screenshots in `evidence/screenshots/`): `opa test --ignore='*.yaml' pipeline/policies -v` (`4/4`), `terraform validate` (`Success`), `helm lint pipeline/helm/novapay` (`0 failed`), `trivy config --skip-dirs "**/.terraform" pipeline/`, and Grafana dashboard imports.
- Tools used: GitHub Actions, ArgoCD, Terraform, Helm, Istio, SonarQube, Trivy, Syft, Cosign, OWASP ZAP, OPA/Conftest, Kyverno, Checkov, HashiCorp Vault, Prometheus/Alertmanager/Grafana/Loki/OpenTelemetry, pgroll, Flyway, k6, Pact, Mermaid, Draw.io.
