# Stage 6 — Dynamic Analysis (DAST)
> **Built by Aqib Ayoub Najar** · Track: DevOps & Cloud Engineer

| Field | Specification |
|---|---|
| Tool & version | OWASP ZAP 2.15+ (automation framework), OpenAPI import, short-lived test credentials from Vault |
| Inputs | Running staging API + OpenAPI spec |
| Outputs | ZAP report (SARIF/JSON) |
| Configuration | Passive + targeted active scan on API (settlement-mutating endpoints excluded in staging data scope); authenticated context; rate-limited |
| Thresholds / quality gate | 0 Critical/High (OWASP Top 10); medium → ticket |
| Failure mode & remediation | Block; false-positive workflow: triage in 24 h, suppression expires in 30 days, CISO ack |
| Retry / skip logic | Retry once on target flake |
| SLA target | 12 min |
| Compliance mapping | RBI 5.1; PCI 6.4, 11.3 (scans), 11.4 (pen-test evidence) |
| Parallelism | Parallel with integration+perf |
