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
