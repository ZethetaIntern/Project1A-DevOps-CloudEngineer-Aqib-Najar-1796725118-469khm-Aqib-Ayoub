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

## Architecture & Controls
- **Authenticated API Scanning:** OWASP ZAP imports the service's OpenAPI 3.x specification and authenticates using short-lived, auto-rotated test credentials fetched from HashiCorp Vault (`30-day` API key rotation, zero plaintext credentials in Git).
- **Safe Active Probing in Staging:** Executes passive inspection on all responses plus rate-limited active scanning for OWASP Top 10 / API Security Top 10 risks (broken object-level authorization, injection, SSRF, missing security headers, TLS misconfiguration), excluding destructive batch-settlement endpoints.
- **Parallel Execution:** Runs simultaneously alongside Stage 5 integration/Pact and `k6` performance tests inside `cd-pipeline.yml` so DAST adds `0` extra minutes to the critical path beyond the 12-minute staging verification window.

## Failure Modes & Remediation
1. **Critical or High OWASP Top 10 finding:** Promotion to Pre-Prod is blocked immediately; ZAP SARIF output highlights the exact endpoint, payload, and HTTP response for developer remediation.
2. **Medium findings:** Logged automatically to the security backlog with remediation SLAs without blocking non-critical releases unless flagged by Security.
3. **False positive handling:** Developer files a triage request within `24 hours`; approved suppressions require CISO acknowledgment and carry a strict `30-day` automatic expiry.

## Audit Evidence & Cross-References
- Emits ZAP SARIF/JSON report and signed `dast-pass` attestation satisfying PCI-DSS v4.0.1 Req `6.4` & `11.3` (automated scanning) and supporting periodic `11.4` penetration testing evidence (see [`ERRATA.md`](../../../ERRATA.md)).
- Next stage: [Stage 7 — Policy & Compliance Gates](07-policy-compliance-gates.md).
