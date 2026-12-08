# Deliverable 5 — Environment Promotion Workflow & Configuration Management

> **Built by Aqib Ayoub Najar** · Track: DevOps & Cloud Engineer

Related: [cd-pipeline.yml](../../pipeline/.github/workflows/cd-pipeline.yml), [Helm values](../../pipeline/helm/novapay/), [ArgoCD apps](../../pipeline/argocd/), [blackout calendar](../../pipeline/scripts/blackout-calendar.yaml).

## 1. Four environments
| Env | Purpose | Data profile | Access | Deploy trigger |
|---|---|---|---|---|
| Development | Feature dev, unit tests | **Synthetic/mock only** | All developers | Automatic on PR merge |
| Staging | Integration, DAST, performance | **Anonymised** production-like (irreversible tokenisation of PII/PAN) | Dev team + QA | Automatic after dev gates pass |
| Pre-Production | UAT, compliance verification, migration rehearsal | **Masked** production subset (format-preserving masking, production-scale row counts) | QA + Compliance + DBA | Manual approval (Tech Lead) after staging |
| Production | Live | Real | SRE + Release Manager only (break-glass audited) | Dual approval (Release Manager + SRE Lead) |

Data masking: Postgres Anonymizer / custom masking jobs run in an isolated pipeline; masked data is verified by a **PII scanner gate** before landing in non-prod; no production restore into dev/staging ever.

## 2. Promotion criteria
**Dev → Staging (automatic):** 100% unit pass · coverage ≥80% line / ≥70% branch · SAST 0 Critical, ≤2 High · artefact signed + pushed with SemVer tag · secret scan clean.
**Staging → Pre-Prod (Tech Lead approval):** integration + Pact contract tests pass · DAST 0 Critical/High · p99 <500 ms at 2× load · Trivy 0 Critical, SBOM archived · licence check passed · `staging-verified` attestation signed.
**Pre-Prod → Production (dual approval):** UAT sign-off by Product Owner (written) · RBI + PCI-DSS gate mapping verified · DB migration rehearsed on production-scale data · runbook reviewed & signed by SRE Lead · CAB approval **or** pre-approved change category (standard changes) · **dual approval RM AND SRE Lead (SoD, different people, neither the author)** · deployment-window check (not blackout/peak; fresh perf test if ≤48 h to high-traffic day) · on-call engineer confirmed & briefed.

## 3. Approval workflow & RBAC
| Role | Can | Cannot |
|---|---|---|
| Developer | open PR, deploy to dev, view staging | approve own PR, touch prod |
| Tech Lead | approve staging → pre-prod, grant Checkov exemptions | approve prod |
| Release Manager | approve prod (1 of 2), manage change records | author code for the release |
| SRE Lead | approve prod (2 of 2), execute break-glass | be the same person as RM |
| CISO | approve gate exceptions (SAST, emergency) | self-approve |
| Product Owner | UAT sign-off | |
Implemented with GitHub Environments (required reviewers per env), [ArgoCD AppProject RBAC](../../pipeline/argocd/appproject-prod.yaml), and [`segregation-of-duties.rego`](../../pipeline/policies/segregation-of-duties.rego). Approval SLAs: Tech Lead 5 min, RM+SRE 10 min (business hours + on-call rota).

## 4. Configuration management ("same artefact, different config")
- **Hierarchy:** base `values.yaml` → environment override (`values-staging.yaml`, `values-production.yaml`) → service override.
- **Secrets:** HashiCorp Vault (Vault Agent injector); DB passwords rotate every **90 days**, API keys every **30 days**; no plaintext secrets in Git/Helm/manifests (gitleaks + Rego guard).
- **Feature flags:** deployed everywhere, OFF in production until ready; rollout 1% → 10% → 50% → 100% mirrors canary and uses the same statistical guard.
- **Drift detection:** ArgoCD compares Git vs live every 3 min → Slack alert; **production auto-heal OFF** (alert + human), staging auto-sync ON.
- **No environment branches:** one `main`, one image digest everywhere; differences only in config.
- **Image promotion:** by digest, never rebuild per environment; Kyverno rejects unsigned images.

## 5. Deployment windows
Blackout calendar codified (`blackout-calendar.yaml`, test results in [evidence](../../evidence/test-results/deployment-window-tests.txt)): peak hours 10–12 and 17–20 IST, salary days (1, 7, 15), month-end (28–31), festivals/RBI settlement/filing/marketing freezes, no Friday deploys after 15:00 IST. Emergency path = CISO + RM approval, expiring in 24 h.

## 6. Hotfix path (expedited, never bypassed)
`hotfix/*` branch → full Stage 1–7 gates → staging-lite (DAST baseline, smoke) → emergency approval (CISO+RM) replaces UAT → canary standard profile. Cannot skip scanning, signing, SoD or staging attestation (OPA `require-attestations`). Retro-review within 2 business days; counts toward Change Failure Rate.
