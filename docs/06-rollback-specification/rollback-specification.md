# Deliverable 6 — Automated Rollback Specification

> **Built by Aqib Ayoub Najar** · Track: DevOps & Cloud Engineer

Alert rules: [`alerts/rollback-alerts.yaml`](alerts/rollback-alerts.yaml) · Routing: [`alerts/alertmanager-routing.yaml`](alerts/alertmanager-routing.yaml) · Executor: [`rollback.sh`](../../pipeline/scripts/rollback.sh) · Metrics source: [D8](../08-observability/observability.md)

**Design rule (Cloudflare 2019):** the rollback path is *independent* of the deploy path — a dedicated controller + break-glass ServiceAccount patches the Istio VirtualService directly; it needs neither ArgoCD nor CI to be healthy.

## 1. Trigger taxonomy
### Category A — Immediate (<60 s), zero human intervention
| # | Trigger | Detection | Threshold |
|---|---|---|---|
| A1 | HTTP 5xx rate | Prometheus (Istio/Spring metrics) | >5% for 60 s |
| A2 | Health-check failure | Synthetic probes + readiness | 3 consecutive failures |
| A3 | OOMKilled | kube-state-metrics | any in prod after deploy |
| A4 | CrashLoopBackOff | kube-state-metrics | 30 s |
| A5 | DB connection-pool exhaustion | pgBouncer / HikariCP | waiting clients >20 or pending >10 for 30 s |
| A6 | Downstream payment-gateway timeouts | app metric | >10% for 60 s (brief incident shows 35%) |
Action: route 100% to stable, freeze rollout, page on-call, open SEV-1/2.

### Category B — Escalated (<15 min)
| # | Trigger | Threshold | Escalation |
|---|---|---|---|
| B1 | p99 latency | >2× baseline for 5 min | page on-call; auto-rollback if unacknowledged in 10 min |
| B2 | Error-budget burn rate | >10× normal for 10 min | same |
| B3 | Transaction success rate | >2 pts below baseline | same; Release Manager notified |
| B4 | Resource saturation | CPU>90% or mem>85% for 5 min | same; HPA check first |

### Category C — Manual decision (surface warnings)
Gradual degradation below thresholds (C1 drift alert), customer-support spike, retroactive compliance failure (e.g., CVE disclosed for shipped image), downstream dependency correlation. On-call + Tech Lead decide using the decision tree in the [runbook](../../runbooks/deployment-runbook.md).

## 2. 8-step rollback workflow
| Step | Action | Automation | Target |
|---|---|---|---|
| 1 Detect | Alert fires | Prometheus → Alertmanager | <15 s |
| 2 Correlate | Is a deployment in progress / recent? Which service/track? Dependency (DB, gateway) vs release? | controller queries deploy annotations + traces | <10 s |
| 3 Freeze | Pause rollout, block new deployments (set `rollout-frozen`) | annotation + ArgoCD sync window | <5 s |
| 4 Rollback | Shift traffic to stable (VS patch) / blue-green flip-back; DB: no schema rollback needed (expand-contract) | `rollback.sh` | <30 s |
| 5 Verify | smoke tests, 5xx dropping, fleet-version check | scripted | <60 s |
| 6 Notify | Slack, status page, RBI-reporting trigger if >30 min | templates | <2 min |
| 7 Incident | SEV classification & commander assigned | PagerDuty | <5 min |
| 8 Post-mortem | Blameless PM within 3 business days; pipeline gap action items | template | ≤3 d |

## 3. Post-rollback verification
1. Smoke suite + synthetic payment (UPI collect/pay) pass.
2. Metric comparison: 5xx, p99, transaction success vs pre-deploy baseline within tolerance for 10 min.
3. Customer-impact assessment: failed/timeout transactions count, retries via idempotency keys, reconciliation job (no double debits / stuck holds); NPCI technical-decline impact.
4. Evidence record written to audit store (rollback is an auditable change).

## 4. Rollback guardrails
- **Rollback-of-rollback protection:** controller allows one automatic rollback per release; repeated triggers escalate to humans.
- **DB:** app rollback is always safe under the [compat matrix](../04-database-migration/database-migration.md); CONTRACT phase is the only irreversible step and has its own gate.
- **Flapping:** 10-min cool-down; hysteresis on thresholds.
- **Game-days:** quarterly chaos exercise proves <60 s end-to-end (Sandbox: chaos engineering).

## 5. Timing evidence for Velocity Audit
Rollback execution (steps 3–5): design target **<60 s**, measured by `duration_s` emitted by `rollback.sh`; full verified recovery <2 min → inside the 20-point (<2 min) band.
