# Research Notes (Day 1)

## Scenario facts (from the brief)
- NovaPay Digital Bank, RBI-licensed. Manual SSH deploys, fortnightly, MTTR 4.5 h, 17 RBI non-conformances, 2 AM manual DB migrations, no observability.
- Stack: Java 21 / Spring Boot 3.x, PostgreSQL 16 + pgBouncer, Redis 7 (3 nodes), RabbitMQ 3.13, Kubernetes 1.29+, Istio, ArgoCD 2.x, Artifactory, Terraform 1.7+, Prometheus/Grafana/Loki/OTel.
- Targets: commit-to-prod < 2 h, MTTR < 15 min, five-nines (99.999% = ~5.26 min downtime/year), 8+ stages, 6+ compliance gates.

## Learning resources per deliverable (3+ each)
| Deliverable | Resources |
|---|---|
| 1 Pipeline | TechWorld with Nana CI/CD tutorial; GitHub Actions docs (reusable workflows); *Accelerate* (Forsgren et al.) |
| 2 Deployment | Viktor Farcic K8s deployment strategies; Google Cloud blue-green with Istio; Istio VirtualService docs |
| 3 Compliance | PCI SSC v4.0.1 quick reference; RBI Master Direction on IT Governance, Risk, Controls and Assurance Practices; OPA/Rego docs |
| 4 DB migration | pgroll docs; PostgreSQL `CREATE INDEX CONCURRENTLY` docs; Flyway docs (`executeInTransaction`) |
| 5 Environments | HashiCorp Vault docs; ArgoCD docs (drift/sync); LaunchDarkly-style flag patterns |
| 6 Rollback | Prometheus alerting rules; Google SRE Workbook (burn-rate alerts); K8s probes docs |
| 7 Runbook | Google SRE book (incident chapters); public postmortems (Cloudflare 2019, Knight 2012) |
| 8 Observability | dora.dev; Sloth/Pyrra; Grafana dashboard docs |

## Key judgement calls
1. **"Commit-to-production < 2 h"** is measured to *100% traffic + verification*; the 24 h bake is a post-release watch period (rollback remains armed) and does not block the metric. A high-risk profile exists that deliberately exceeds 2 h.
2. **Hotfix = expedited, never bypassed.** Enforced technically (admission control) not by policy documents.
3. **Production sync in ArgoCD is gated**, not auto-sync, so dual approval cannot be bypassed by a Git push.
4. Reference snippets in the brief contain bugs; fixes are catalogued in `ERRATA.md` (section C).
5. PCI-DSS v4.0 was superseded by v4.0.1; mappings cite v4.0 numbering (unchanged for the requirements used).
