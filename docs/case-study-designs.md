# Case-Study Simulation Designs (Part C)

> **Built by Aqib Ayoub Najar** · Track: DevOps & Cloud Engineer

## 1. Knight Capital — fleet verification step
Implemented: [`verify_fleet_version.sh`](../pipeline/scripts/verify_fleet_version.sh), run in pre-prod, after every prod phase and at 100%.
| Requirement | Design |
|---|---|
| (a) all pods run same image hash | compares every Running pod's `imageID` to the signed target digest |
| (b) config consistency | `novapay.io/config-hash` annotation must have exactly 1 distinct value fleet-wide |
| (c) kill-switch on mismatch | `--kill-switch` invokes `rollback.sh` (traffic to stable, freeze) + SEV-1 page; exit code 3 fails the pipeline |
| (d) pre-deploy inventory | script prints inventory (pod, digest, config hash) which is stored as audit evidence BEFORE the change |
Plus: dead-code removal policy (feature flags removed within 2 releases; repurposed flags forbidden — Knight reused an old flag), flags default OFF, kill-switch flag per risky path.

## 2. YES Bank — observability that detects UPI failure within 30 s
- **Detection:** synthetic UPI pay/collect probe every 10 s from 3 regions + RED metrics; alert `for: 20s` on success-rate <98% or technical-decline rate (TD) above NPCI-tolerated baseline → detection ≤30 s.
- **Rules:** see [rollback-alerts.yaml](06-rollback-specification/alerts/rollback-alerts.yaml) (A1, A6, B3) + `UpiTechnicalDeclineSpike` in D8.
- **Escalation:** SEV-1 → on-call (page, <5 min) → CTO+CISO+VP Eng; 30-min comms cadence.
- **Status page:** Alertmanager webhook → Statuspage API (auto "Investigating" for SEV-1/2; human edits afterwards).
- **RBI reporting:** timer starts at SEV-1/2 declaration; at **T+30 min** a task is auto-created for Compliance with a pre-filled incident-report template (impact, systems, start time, mitigation); submission per RBI timelines (verify current regulation: cyber/IT incident reporting timelines).
- Capacity: HPA + load tests at 3–5× (moratorium-style spike).

## 3. Cloudflare — configuration change pipeline (WAF/security rules)
1. Rule PR → same Stage 1–7 gates (config is code).
2. **Pre-deploy perf gate:** replay 24 h traffic sample through staging WAF; compare CPU, memory, latency vs baseline (fail if CPU +15% or p99 +20%).
3. **Canary:** one cluster/AZ at 1% → 10% → 100% with the same analysis script; **no global push**.
4. **Circuit breaker:** if WAF-node CPU >80% → rule auto-disabled (fail-open for non-critical rules; fail-closed list for critical ones) via independent control path.
5. **Independent rollback:** kill-switch API/feature flag outside the deploy system; break-glass access tested quarterly.
Facts to verify before quoting: outage ~27 min, traffic drop ~82% (ERRATA #3).

## 4. SBI YONO — blackout calendar & auto-scaling
- [`blackout-calendar.yaml`](../pipeline/scripts/blackout-calendar.yaml) + [`deployment_window_check.py`](../pipeline/scripts/deployment_window_check.py): salary days 1/7/15, month-end 28–31, festivals (Diwali, Eid, Christmas, Holi), RBI settlement, filings, campaigns; peak hours 10–12, 17–20 IST. **8/8 unit scenarios pass** ([results](../evidence/test-results/deployment-window-tests.txt)).
- **Auto-scaling triggers:** CPU >70%, RabbitMQ queue depth >1000, p99 >300 ms (in [HPA template](../pipeline/helm/novapay/templates/hpa.yaml) and alert rules).
- **Mandatory perf test** before any deploy within 48 h of a high-traffic window (exit code 2 → pipeline requires fresh k6 run at 3–5× load).
- **Synthetic monitoring** (Grafana Synthetic Monitoring/blackbox) for user-visible journeys; pgBouncer pool sizing validated at burst load.
