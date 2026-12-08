# Stage 8 — Deployment & Verification
> **Built by Aqib Ayoub Najar** · Track: DevOps & Cloud Engineer

| Field | Specification |
|---|---|
| Tool & version | ArgoCD 2.x (manual-sync prod), Istio VirtualService/DestinationRule, canary_analysis.py, Prometheus, synthetic transactions |
| Inputs | Signed, approved release manifest |
| Outputs | Deployment record, verification evidence, rollback record if any |
| Configuration | Blue-green or canary per risk class; fleet version-consistency check (all pods same digest); smoke tests; synthetic payment; auto-rollback Category A/B |
| Thresholds / quality gate | See Deliverables 2 and 6: error <0.1%/0.05%, p99 <200 ms, composite score ≥ baseline, 95% CI |
| Failure mode & remediation | Auto-rollback <60 s Category A; escalated B; manual C |
| Retry / skip logic | No retry of failed canary phase: roll back, fix, re-run pipeline |
| SLA target | 6 + 25 + 5 min |
| Compliance mapping | RBI 4.2, 6.3; PCI 6.5 |
| Parallelism | Phase-sequential by design |

## Architecture & Controls
- **Gated GitOps Delivery:** Unlike Staging, [`app-production.yaml`](../../../pipeline/argocd/app-production.yaml) disables blind auto-sync on `HEAD`; production sync is triggered explicitly by [`argocd-sync.sh`](../../../pipeline/scripts/argocd-sync.sh) only after Stage 7 passes and dual approval (`Release Manager + SRE Lead`) is signed.
- **Progressive Traffic & Statistical Verification:** [`deploy-canary.sh`](../../../pipeline/scripts/deploy-canary.sh) steps Istio [`VirtualService`](../../../pipeline/helm/novapay/templates/virtualservice.yaml) weights through `1–2% → 5–10% → 25–50% → 100%` using [`set-weight.sh`](../../../pipeline/scripts/set-weight.sh). At every step, [`canary_analysis.py`](../../../pipeline/scripts/canary_analysis.py) compares the canary against the 7-day rolling baseline via Welch's t-test, chi-squared test, and a practical-significance guard (`5/5` unit tests passing in [`01-python-gates-tests.png`](../../../evidence/screenshots/01-python-gates-tests.png)).
- **Post-Deploy Fleet Integrity:** [`verify_fleet_version.sh`](../../../pipeline/scripts/verify_fleet_version.sh) confirms `100%` of running pods match the exact approved `@sha256:` image digest (preventing partial-fleet drift as seen in Knight Capital).
- **Independent Automated Rollback:** [`rollback.sh`](../../../pipeline/scripts/rollback.sh) patches Istio directly without depending on ArgoCD or GitHub Actions, cutting traffic back to `100%` stable in `<60 seconds` on any Category A breach.

## Failure Modes & Remediation
1. **Category A trigger (`5xx > 5%`, 3 failed health probes, OOMKill, CrashLoop, DB pool exhaustion):** Instant automated rollback in `<60s` with zero human delay.
2. **Category B trigger (`p99 > 2×`, burn rate `> 10×`, tx success `-2%`):** PagerDuty/Slack escalation; auto-rollback if unacknowledged within 10 min.
3. **Partial fleet version mismatch:** `verify_fleet_version.sh` triggers immediate rollback and quarantines stale pods.

## Audit Evidence & Cross-References
- Logs final deployment state, statistical canary scores, synthetic UPI verification, and any rollback event to the WORM audit trail and Grafana DORA dashboards ([Deliverable 8](../../08-observability/observability.md)).
- Related specs: [Deployment Strategies](../../02-deployment-strategies/deployment-strategies.md) · [Rollback Specification](../../06-rollback-specification/rollback-specification.md).
