# Post-Mortem — INC-4471: Hotfix canary caused 5xx, DB pool exhaustion, gateway timeouts (SIMULATED)

> **Built by Aqib Ayoub Najar** · Track: DevOps & Cloud Engineer · **Note: Simulated exercise — figures are assumptions.**

| Field | Value |
|---|---|
| Date / time | Fri 17:07–17:32 IST (simulated) |
| Severity | SEV-1 (shared DB impact) |
| Duration | 25 min to full resolution; **85 s** to restore traffic |
| IC | SRE-1 |
| Customer impact (assumed) | ~10% of requests hit canary; ~12% of those failed; stable traffic degraded for <60 s from pool exhaustion → est. 2–3 k failed payments, all reconciled via idempotency keys |

## Summary
A hotfix that skipped staging reached the production canary at peak time. A connection-handling defect exhausted the primary's connection pool; downstream payment-gateway timeouts rose to 35%. Automated Category-A rollback restored service in 85 s.

## Root cause & contributing factors (5 whys)
1. Why errors? Canary pods exhausted DB connections. → 2. Why? Hotfix introduced a connection leak (hypothesis). → 3. Why not caught? Staging, DAST, perf (leak detection) skipped. → 4. Why skipped? Hotfix path was *bypassed*, not expedited; a human override existed. → 5. Why possible? Admission policy did not require the staging attestation and prod write access was not restricted to the CD identity at that time.

## What went well / badly / lucky
- Well: auto-rollback <60 s, clear roles, comms in 2 min, idempotency prevented double debits.
- Badly: bypass possible; DB sessions needed manual termination; shared pool let canary hurt stable.
- Lucky: canary was only ~10% of traffic; incident not during the 18:00 UPI peak maximum.

## Action items
| # | Action | Owner | Due | Type |
|---|---|---|---|---|
| 1 | Enforce `staging-verified` attestation at admission | Platform | +7 d | prevent |
| 2 | Remove human write access to prod namespaces | SRE Lead | +14 d | prevent |
| 3 | Add DB-pool leak test to perf stage | QA lead | +14 d | detect |
| 4 | Per-service pgBouncer pool limits | DBA | +21 d | mitigate |
| 5 | Gateway retry budget + circuit breaker | Payments team | +30 d | mitigate |
| 6 | Game-day replay | SRE | next quarter | practice |
## Regulatory
Duration <30 min → no RBI report triggered; Compliance recorded the decision and evidence.
