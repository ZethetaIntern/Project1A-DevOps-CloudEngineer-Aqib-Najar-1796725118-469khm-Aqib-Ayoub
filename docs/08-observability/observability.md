# Deliverable 8 — Observability, DORA & Dashboards

> **Built by Aqib Ayoub Najar** · Track: DevOps & Cloud Engineer

Dashboards (Grafana JSON): [engineering](../../dashboards/grafana/engineering.json) · [management](../../dashboards/grafana/management.json) · [regulatory](../../dashboards/grafana/regulatory.json) · Wireframes: [`dashboards/mockups/`](../../dashboards/mockups/) · Alert rules: [pipeline-alerts.yaml](../../dashboards/alerts/pipeline-alerts.yaml), [rollback-alerts.yaml](../06-rollback-specification/alerts/rollback-alerts.yaml)

## 1. DORA metrics — baseline, target, measurement
| Metric | Today (brief) | Target ("elite") | How measured |
|---|---|---|---|
| Deployment frequency | once / 2 weeks | multiple per day | count of prod deployment events (ArgoCD/CD job → \`novapay_deployments_total\`) |
| Lead time for changes | days–weeks | **<2 h hard (design ≈98 min)**; <1 h stretch for small changes | timestamp diff: commit time → 100% prod traffic; emitted by CD job as histogram |
| Change failure rate | 3 incidents in Q4 2025 traced to untested deploys | <5% | (rollbacks + hotfixes) ÷ deploys, 30-day window |
| MTTR | 4.5 h | **<15 min** (brief) — DORA elite <1 h | incident start (alert) → verified resolution; auto-rollback makes detection→recovery ≈1–2 min |
Instrumentation: CD job pushes event metrics to Pushgateway/OTel; Grafana computes tiers; tier shown on Management dashboard.

## 2. Pipeline-specific metrics (20)
**Build/CI:** (1) build success rate >95% · (2) flaky-test rate & top-10 flaky tests · (3) cache hit rate (Gradle, Docker layers) · (4) pipeline duration p50/p90 · (5) PR feedback-loop time (<10 min target) · (6) queue time for runners.
**Compliance/security:** (7) gate pass rate per gate (G1–G9) · (8) false-positive rate per scanner · (9) open Critical/High vulns in prod images · (10) mean time to remediate vulns · (11) active exceptions & days to expiry · (12) % changes with complete audit record · (13) % prod images signed & attested · (14) SoD violations blocked.
**Deployment:** (15) deployment duration · (16) rollback frequency & trigger distribution (A/B/C) · (17) canary phase hold/abort rate · (18) fleet-consistency failures · (19) blackout-window blocks/emergency overrides · (20) drift detections per week.

## 3. Dashboards (wireframes in `dashboards/mockups/`)
| Dashboard | Audience | Content |
|---|---|---|
| **Engineering** (real-time) | SRE, devs | DORA stats, 5xx & p99 canary vs stable, error-budget gauge, pipeline duration, rollback triggers, queue/DB panels |
| **Management** (weekly/monthly) | CTO, VP Eng | deployments/week, DORA tier, commit→prod p90, availability, open RBI non-conformances (17 → target 0), gate pass rates, developer friction |
| **Regulatory** (audit-ready) | Head Compliance, RBI auditor | audit-evidence completeness, active exceptions with expiry, SoD compliance %, vulnerabilities in prod, signed-image ratio, incident-reporting timeliness, secrets-rotation compliance |

## 4. SLOs and error budget (five-nines)
99.999% availability ⇒ **5.26 min/year** (26 s/month) error budget. Implemented with Sloth/Pyrra multi-window burn-rate alerts (B2 = >10× for 10 min). Because the budget is tiny, the design relies on: canary blast-radius limits (1–2% first), <60 s auto-rollback, multi-AZ + PDB, graceful draining, and **zero-downtime migrations** — maintenance windows are no longer allowed to consume budget. *Honest note:* five-nines also depends on the platform (multi-region DR, upstream NPCI/gateway availability) — pipeline design is necessary, not sufficient.

## 5. Alerting strategy (severity-based routing)
| Severity | Examples | Route | Response |
|---|---|---|---|
| Critical / Cat A | 5xx>5%, health fail, OOM | rollback controller **and** PagerDuty (SEV-1/2) | auto + page <5 min |
| Warning / Cat B | p99 2×, burn rate, success drop | PagerDuty on-call, Slack | ack ≤10 min or auto-rollback |
| Info / Cat C | drift, flaky tests, exception expiry | Slack channels, tickets | next business day |
Escalation: primary on-call → secondary (5 min) → SRE Lead (10 min) → VP Eng/CTO (SEV-1). Anti-fatigue: grouping, inhibition (child alerts muted when Cat A fires), alert reviews monthly.

## 6. Logs and traces
OpenTelemetry traces (trace-id in every log line + audit record); Loki for logs with PII redaction at source; 3-month hot / 1-year+ retention per PCI 10.x; correlation panel links deployment annotation → metrics → traces.
