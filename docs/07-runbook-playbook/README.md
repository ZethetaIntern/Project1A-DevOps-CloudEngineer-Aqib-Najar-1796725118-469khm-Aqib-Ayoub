# Deliverable 7 — Production Runbook & Incident Response Playbook

> **Built by Aqib Ayoub Najar** · Track: DevOps & Cloud Engineer

## 1. Deliverable Location & Scope
The operational procedures live at the repository root under [`runbooks/`](../../runbooks/) to make them immediately discoverable by on-call engineers during a 3 AM incident:

| Document | Purpose | Key Contents |
|---|---|---|
| [`runbooks/deployment-runbook.md`](../../runbooks/deployment-runbook.md) | Standard & hotfix production release execution | 8-item pre-deployment checklist with mandatory evidence links, step-by-step release decision tree, post-deploy verification, emergency rollback commands |
| [`runbooks/incident-playbook.md`](../../runbooks/incident-playbook.md) | Incident triage, escalation, and recovery | SEV-1 through SEV-4 classification, 7-step response workflow, internal Slack / external status-page / executive templates, post-mortem template |
| [`evidence/incident-simulation.md`](../../evidence/incident-simulation.md) | Tabletop validation (Friday 5:07 PM UPI peak outage) | Timestamped walkthrough (`T+0` to `T+8m`), automated Category-A rollback trace, root-cause pipeline gate analysis |
| [`evidence/post-mortem.md`](../../evidence/post-mortem.md) | Blameless post-incident review | Timeline, contributing factors, preventive controls (removing human production write access) |

## 2. Severity Response SLAs & Regulatory Notification
| Severity | Trigger Example | Ack SLA | Escalation | Update Cadence |
|---|---|---|---|---|
| **SEV-1** | Complete UPI outage, >5% 5xx, data corruption | `< 5 min` | CTO + CISO + VP Eng (+ Head of Compliance if RBI/NPCI reportable) | Every 30 min |
| **SEV-2** | Major degradation affecting >10% users | `< 15 min` | VP Eng + SRE Lead | Every 60 min |
| **SEV-3** | Minor feature degradation with workaround | `< 1 hour` | SRE On-Call + Tech Lead | As needed |
| **SEV-4** | Cosmetic defect, zero customer/SLO impact | Next business day | Assigned service engineer | On ticket |

## 3. Cross-References
- Rollback trigger taxonomy & independent script: [Deliverable 6 — Rollback Specification](../06-rollback-specification/rollback-specification.md) · [`rollback.sh`](../../pipeline/scripts/rollback.sh)
- Alert routing & burn-rate rules: [`alertmanager-routing.yaml`](../06-rollback-specification/alerts/alertmanager-routing.yaml) · [`rollback-alerts.yaml`](../06-rollback-specification/alerts/rollback-alerts.yaml)
- Compliance & audit logging controls: [Deliverable 3 — Compliance Gates](../03-compliance-gates/compliance-gates.md)
