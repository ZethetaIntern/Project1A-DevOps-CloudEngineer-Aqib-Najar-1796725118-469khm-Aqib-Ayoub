# Research Notes & Architecture Trade-Offs

> **Built by Aqib Ayoub Najar** · Track: DevOps & Cloud Engineer

## 1. Scenario Baseline (NovaPay Digital Bank)
- **Current state:** RBI-licensed digital bank deploying fortnightly via manual SSH; 3 Q4-2025 production incidents caused by untested deployments; `4.5-hour` MTTR; `0` automated compliance scanning; `17` open RBI audit non-conformances; `2 AM` manual database maintenance windows; zero proactive observability.
- **Target stack:** Java 21 / Spring Boot 3.x microservices, PostgreSQL 16 + pgBouncer, Redis 7 (3-node cluster), RabbitMQ 3.13, Kubernetes 1.29+ (EKS), Istio service mesh, ArgoCD 2.x, JFrog Artifactory, Terraform 1.7+, HashiCorp Vault, Prometheus / Grafana / Loki / OpenTelemetry.
- **Hard targets:** `8+` canonical pipeline stages, `6+` blocking compliance gates (implemented `9`), commit-to-production `< 2 hours` (estimated `~98 min` standard profile), MTTR `< 15 min` (`< 60s` Category-A auto-rollback), five-nines (`99.999%` ≈ `5.26 min/year` downtime budget).

## 2. Learning Resources per Deliverable (3+ Each)
| Deliverable | Resources Reviewed | Key Takeaway Applied |
|---|---|---|
| **D1 Pipeline** | TechWorld with Nana CI/CD tutorial; GitHub Actions reusable workflows docs; *Accelerate* (Forsgren, Humble, Kim) | Fan out SAST, SCA, licence, and Checkov in parallel to hit `< 2 h` lead time while keeping ~8 min PR feedback |
| **D2 Deployment** | Viktor Farcic K8s deployment strategies; Google Cloud Istio blue-green guide; Istio VirtualService reference | Use atomic VirtualService patches + 30–60s HTTP / 5m settlement draining + practical significance guard in Welch t-test |
| **D3 Compliance** | PCI SSC v4.0.1 quick reference; RBI Master Direction on IT Governance, Risk, Controls & Assurance; OPA Rego v1 docs | Map all 9 gates to RBI/PCI sections, distinguish PCI 11.3 (scanning) vs 11.4 (pen testing), enforce SoD in Rego |
| **D4 DB Migration** | `pgroll` documentation; PostgreSQL `CREATE INDEX CONCURRENTLY` docs; Flyway `executeInTransaction` reference | Separate concurrent index creation from transactional migrations; throttle external batch backfill (`1,000` rows/tx) |
| **D5 Environments** | HashiCorp Vault Agent Injector docs; ArgoCD drift/sync docs; progressive feature-flag patterns | Promote identical Cosign-signed `@sha256` digest across all 4 environments; disable prod blind auto-sync |
| **D6 Rollback** | Prometheus alerting rules docs; Google SRE Workbook (multi-window burn-rate alerts); K8s probe lifecycle docs | Keep `rollback.sh` independent of ArgoCD/GitHub Actions so CI/GitOps outages cannot block recovery |
| **D7 Runbook** | Google SRE Book (incident response chapters); public post-mortems (Knight Capital 2012, Cloudflare 2019) | Include 8-item pre-deploy evidence checklist, 30s fleet digest verification, and SEV-1..4 comms templates |
| **D8 Observability** | `dora.dev` 2024 report; Sloth/Pyrra SLO tooling; Grafana provisioning JSON schema | Track all 4 DORA metrics alongside 20 CI/gate/rollback metrics across Engineering, Management, and Regulatory views |

## 3. Key Architecture & Judgement Calls
1. **Commit-to-Production `< 2 h` vs 24h Canary Bake:** Measured to *100% traffic + post-deploy verification* (`~98 min` standard path). The 24-hour bake is a post-release observation period with automated rollback armed, and a separate high-risk canary profile (`15/30/60 min + 24h`) applies to payment-core and schema `CONTRACT` deployments.
2. **Hotfix Governance:** Hotfixes follow an expedited pipeline queue, never a bypassed pipeline — enforced technically at cluster admission via Kyverno image signature + `staging-verified` attestation checks.
3. **Production GitOps Safety:** Production ArgoCD sync is gated (`argocd-sync.sh`) rather than auto-synced on `HEAD` so dual approval (`Release Manager ≠ SRE Lead ≠ Author`) cannot be circumvented by a direct Git commit.
4. **Regulatory Version Precision:** PCI-DSS v4.0 was updated to v4.0.1 (with future-dated requirements mandatory from March 31, 2025). All mappings align to v4.0/v4.0.1 numbering and document the Appendix reference bugs in [`ERRATA.md`](../ERRATA.md).

## 4. Local Validation Log
The following checks were executed locally against repository artefacts (evidence in [`evidence/screenshots/`](../evidence/screenshots/) and [`evidence/test-results/`](../evidence/test-results/)):
- **Python statistical & scheduling gates:** `test_canary_analysis.py` (`5/5 PASS`), `test_deployment_window.py` (`9/9 PASS`), `backfill_batches.py --dry-run`.
- **Policy-as-Code:** `opa test --ignore='*.yaml' pipeline/policies -v` (`4/4 PASS` after fixing Rego v1 block syntax).
- **Infrastructure & Packaging:** `terraform init -backend=false && terraform validate` (`Success!`), `helm lint pipeline/helm/novapay` (`1 chart linted, 0 failed`).
- **IaC Security Scan:** `trivy config --skip-dirs "**/.terraform" pipeline/` (`0 Critical / 0 High` across NovaPay manifests after adding S3 CMK encryption, full EKS control plane logs, and container UID/GID hardening).
- **Dashboards:** Imported all three Grafana JSON dashboards (`engineering.json`, `management.json`, `regulatory.json`) locally.
