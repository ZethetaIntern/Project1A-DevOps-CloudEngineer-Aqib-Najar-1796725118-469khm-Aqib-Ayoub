# Stage 3 — Static Analysis (SAST)
> **Built by Aqib Ayoub Najar** · Track: DevOps & Cloud Engineer

| Field | Specification |
|---|---|
| Tool & version | SonarQube 10.x, custom NovaPay quality profile (PII logging, weak crypto, SQL injection, hard-coded secrets); Semgrep supplementary |
| Inputs | Source, coverage report |
| Outputs | Quality-gate result JSON, Sonar task ID |
| Configuration | Custom rules: no PII (PAN, Aadhaar) in logs, AES-GCM only, parameterised queries only. New-code gate (Clean-as-You-Code) |
| Thresholds / quality gate | 0 Critical, ≤2 High, debt ratio ≤5% on new code, coverage ≥80%, trend-based gate (no regression vs 7-day baseline) |
| Failure mode & remediation | Block + auto-ticket (Jira) to author; exception: CISO approval ≤24 h, auto-expiry |
| Retry / skip logic | Retry on scanner infrastructure error x2; no skip |
| SLA target | 6 min |
| Compliance mapping | RBI 5.1; PCI 6.2.4 |
| Parallelism | Parallel with scans |
