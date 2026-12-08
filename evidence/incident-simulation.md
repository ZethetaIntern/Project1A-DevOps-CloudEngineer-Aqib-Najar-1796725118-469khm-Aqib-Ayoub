# Incident Simulation — Friday 5:07 PM IST (Part B, Section B5)

> **Built by Aqib Ayoub Najar** · Track: DevOps & Cloud Engineer · **Note: This is a tabletop simulation — all numbers/times are simulated assumptions, not measured production data.**

**Scenario:** A developer pushed a "critical hotfix" that bypassed staging. Canary has run 8 min (phase 2, ~10% traffic). Simultaneous alerts: HTTP 500 = 12% (threshold 5%), PostgreSQL pool exhaustion on primary (HIGH), payment-gateway timeouts 35% (CRITICAL).

## 1. Alert → control mapping
| Alert | Rollback rule | Category |
|---|---|---|
| 500 rate 12% | A1 (>5% for 60 s) | A — auto |
| DB pool exhaustion | A5 | A — auto |
| Gateway timeouts 35% | A6 (>10% for 60 s) | A — auto |
Three Category-A triggers fire together → rollback is automatic; humans handle command, communication and verification.

## 2. Decision timeline (IST)
| T+ | Clock | Actor | Decision / action |
|---|---|---|---|
| T+0 | 17:07:00 | Prometheus | A1, A5, A6 enter *pending* (`for:` windows start) |
| T+10 s | 17:07:10 | PagerDuty | Page primary on-call (SRE-1) |
| T+30 s | 17:07:30 | SRE-1 | Ack; triage: deploy in progress (annotation `CHG-4471 hotfix`), 3 correlated alerts after deploy → **SEV-1 declared** (DB primary is *shared*: pool exhaustion hurts stable traffic too; payments failing). Incident Commander (IC) = SRE-1; page SRE Lead |
| T+60 s | 17:08:00 | Alertmanager → rollback-controller | A1/A5/A6 fire → **auto-rollback** begins: freeze rollout, VirtualService 100% → stable |
| T+85 s | 17:08:25 | rollback.sh | Traffic on stable; canary scaled to 0; `duration_s=25` logged; deployment frozen for CHG-4471 |
| T+2 m | 17:09:00 | Comms lead | Slack #incident-4471 initial acknowledgement; status page "Investigating — some payments failing; funds safe" |
| T+3 m | 17:10:00 | SRE-1 | Verify: 5xx 12% → 0.2%; gateway timeouts falling; **pool still elevated** — check leaked connections |
| T+5 m | 17:12:00 | DBA on-call | Kill idle-in-transaction sessions from canary pods (`pg_terminate_backend` for canary app user); pool normalises |
| T+8 m | 17:15:00 | SRE-1 | Fleet check: all pods on previous digest ✔; synthetic UPI txn ✔; success rate back to baseline |
| T+10 m | 17:17:00 | IC | Hold for 10 min stability; Compliance told (duration <30 min → no RBI report expected, log decision) |
| T+25 m | 17:32:00 | IC | **Resolved**; resolution message; schedule reconciliation of in-flight txns (idempotency keys → no double debit) |
| T+30 m | 17:37:00 | IC | Release freeze for hotfix path until review; post-mortem scheduled in 3 business days |

**MTTR (simulated):** detection → traffic restored ≈ 85 s; full verification 8 min (vs 4.5 h today).

## 3. Did the pipeline design prevent this? — gap analysis
**Yes, three independent controls should have stopped this deploy before it reached production:**
1. **`staging-verified` attestation** (OPA `require-attestations` + Kyverno `verifyImages`) — a build that bypassed staging has none → admission rejected.
2. **Deployment-window gate (G8)** — Friday 17:07 is inside peak hours (17–20 IST) *and* after the Friday 15:00 cut-off → blocked.
3. **Dual approval / SoD (G7)** — "critical hotfix" needs CISO + Release Manager emergency approval; author cannot approve.
**How could it still have happened?** An over-broad break-glass role or admin overrode a control. Missing gate identified: *no technical prevention of direct `kubectl`/Helm deploys by humans* → add: remove human write access to prod namespaces (ArgoCD-only), Kyverno rule requiring `novapay.io/change-id` label from the CD service account, alert on any prod change not originating from the CD identity.
**Probable defect (hypothesis):** connection leak/N+1 query in the hotfix → pool exhaustion → timeouts → retries amplify gateway timeouts. Confirm with canary-pod traces and `pg_stat_activity`.

## 4. Pipeline improvements raised
| # | Improvement | Type |
|---|---|---|
| 1 | Block human prod writes; CD identity only | prevent |
| 2 | DB pool saturation test in perf stage (leak detector) | prevent |
| 3 | Per-service DB connection limits (pgBouncer per-user pool) so canary cannot starve stable | mitigate |
| 4 | Retry budget / circuit breaker toward payment gateway (no retry storms) | mitigate |
| 5 | Quarterly game-day replaying this scenario | detect/practice |
