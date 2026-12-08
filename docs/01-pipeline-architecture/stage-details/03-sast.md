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

## Architecture & Controls
- **Reusable Multi-Service Scanning:** Shared [`reusable-sast.yml`](../../../pipeline/.github/workflows/reusable-sast.yml) standardizes SonarQube execution across all 10+ NovaPay microservices while letting each repository pass its `sonar_project_key` and coverage threshold.
- **Banking-Specific Rule Profile:** Beyond OWASP Top 10 injection/XSS checks, NovaPay's custom SonarQube + Semgrep profile flags:
  - Plaintext PAN, CVV, Aadhaar, or mobile numbers passed to structured loggers (`PCI 3.x / RBI data privacy`).
  - Deprecated ciphers/hashes (`MD5`, `SHA-1`, `AES/ECB`) in favor of `AES-GCM` / `SHA-256`.
  - Unparameterised JDBC/JPA string concatenation (`SQL injection`).
- **Parallel Execution:** Runs concurrently with Stage 4 (Trivy/SBOM), Licence checks, and Checkov IaC scans after Stage 2 completes, keeping the critical path bounded by the longest parallel branch.

## Failure Modes & Remediation
1. **Critical finding or `>2` High findings:** Quality gate fails and blocks promotion to Staging; an automated Jira ticket is assigned to the PR author with exact file/line remediation guidance.
2. **False positive / urgent business override:** Developer submits a documented justification; only the **CISO** can grant a time-boxed `24-hour` exception recorded in the audit log, after which the gate automatically re-enforces.
3. **SonarQube API timeout:** Up to 2 automatic infrastructure retries; never silently passes on scanner outage ("fail closed").

## Audit Evidence & Cross-References
- Produces SonarQube quality-gate JSON, task ID, and signed SAST attestation (`sast-pass`) consumed by [`require-attestations.rego`](../../../pipeline/policies/require-attestations.rego).
- Next stage: [Stage 4 — Dependency & Container Scanning](04-dependency-container-scan.md) · Gate mapping: [G3 in Compliance Gates](../../03-compliance-gates/compliance-gates.md).
