# Deliverable 3 — Automated Compliance Gates

> **Built by Aqib Ayoub Najar** · Track: DevOps & Cloud Engineer

Policies: [`pipeline/policies/`](../../pipeline/policies/) · Audit schema: [`audit-record.schema.json`](audit-record.schema.json) · Orchestration: [`gate-orchestration.png`](gate-orchestration.png)

> Regulatory notes: RBI section labels (4.2, 4.3 …) follow the project brief's mapping table; verify them against the actual RBI Master Direction before real-world use. PCI-DSS citations use v4.0/v4.0.1 numbering with the **11.3 vs 11.4 correction** (see [ERRATA](../../ERRATA.md)).

## 1. Gate catalogue (9 gates; brief requires ≥6)
| # | Gate | Tool | Pass threshold | On failure | Exception process (time-bound) | RBI | PCI-DSS v4.0 |
|---|---|---|---|---|---|---|---|
| G1 | SAST | SonarQube | 0 Critical; ≤2 High; coverage ≥80% line/≥70% branch; debt ≤5% new code | Block + auto Jira ticket to author | CISO approval ≤24 h; auto-expires 7 d | 5.1 | 6.2 |
| G2 | DAST | OWASP ZAP | 0 Critical/High (OWASP Top 10); Medium → ticket | Block | Risk-acceptance form + TRC; expires 30 d | 5.1 | 6.4, 11.3 |
| G3 | Dependency / container | Trivy + Syft | 0 Critical (CVSS ≥9.0); High blocks if CVSS>8.0 or KEV; SBOM generated+attested | Block | 72 h remediation window; VEX for false positives | 5.1, 7.2 | 6.3 |
| G4 | Licence | FOSSA / Scancode | No GPL/AGPL/SSPL in distributed deps | Legal review triggered | Legal sign-off; expires 90 d | 7.2 | 12.8 (3rd party) |
| G5 | Policy (K8s admission) | OPA/Conftest + Kyverno | All Rego/Kyverno policies pass; image signed; attestations present | Deployment rejected | Dual approval override (CISO + Head Compliance), ≤24 h | 4.2, 5.4 | 6.5 |
| G6 | Infra-as-code | Checkov | No privileged containers; limits set; encryption on; no public buckets | PR blocked | Tech Lead exemption, ≤14 d | 4.2, 5.4 | 1.x, 2.2 |
| G7 | Segregation of duties | OPA (`sod.rego`) | Author ≠ approver; RM ≠ SRE Lead; 2 distinct prod approvals | Block | None (no override — SoD is non-waivable) | 4.3 | 6.5 |
| G8 | Deployment window | `deployment_window_check.py` + OPA | Not blackout/peak; fresh perf test if ≤48 h before high-traffic day | Block / require perf test | Emergency: CISO + RM, 24 h | 4.2, 6.3 | 6.5 |
| G9 | Audit evidence | audit schema + WORM bucket | Record written & hash-chained for every gate | Block (fail-closed) | none | 6.1 | 10.2 |

Also: training verification (PCI 12.6) is an *entry check* in Stage 1 — committers must have current security-training status in the identity provider; a periodic pen-test calendar covers PCI 11.4.

## 2. Remediation guidance (per failure type)
| Failure | Guidance given to developer (in PR comment) |
|---|---|
| SAST: PII in logs | Replace with masked token helper; link to coding standard |
| SAST: SQL injection | Use parameterised queries / JPA; example snippet |
| Trivy Critical | Bump dependency/base image; if no fix: VEX with compensating control + CISO exception |
| Licence GPL | Replace library (alternatives list) or request Legal exception |
| Policy: privileged | Remove `privileged: true`; use specific capabilities |
| DAST finding | Finding ID → OWASP cheat-sheet link; retest in ephemeral env |

## 3. Exception workflow
1. Requester files exception (gate, finding IDs, justification, compensating control, requested duration).
2. Approver per gate table (never the author or requester). 
3. Exception is a **signed record** in the audit store with `expires_at`; policy engine reads active exceptions → auto-expiry returns the gate to blocking.
4. Weekly exception report to CISO/Compliance; exceptions >3 per service/quarter escalate to TRC.

## 4. Audit trail
Structured JSON per [schema](audit-record.schema.json); written to S3 Object Lock (COMPLIANCE mode, 7 y retention — [Terraform](../../pipeline/terraform/modules/audit-bucket/main.tf)); each record carries `record_hash` chained to the previous run's hash (tamper evidence). Example:
```json
{"schema_version":"1.0","timestamp":"2026-12-02T09:41:07Z","gate":"sast","decision":"pass","commit_sha":"a1b2c3d","image_digest":"sha256:9f..","pipeline_run_id":"8123456789","environment":"staging","actor":"dev.sharma","thresholds":{"critical":0,"high_max":2,"coverage_min":80},"findings":{"critical":0,"high":1,"medium":4},"regulatory_mapping":["RBI-5.1","PCI-6.2"],"evidence_uri":"s3://novapay-pipeline-audit/audit/8123456789-sast.json"}
```

## 5. RBI audit: how this closes the 17 non-conformances
The brief doesn't list the 17 findings; the table maps *typical* IT-risk non-conformance themes to the control that closes each, and lists the evidence an auditor can pull. **Replace with the actual finding IDs when available.**

| Theme | # (illustrative) | Closing control | Evidence |
|---|---|---|---|
| Unauthorised / untracked change | 3 | PR + signed commits + change-id labels (G5, G9) | audit records, Git history |
| Missing testing before release | 3 | Stages 2/5/6 blocking gates | test + scan reports |
| No segregation of duties | 2 | G7 + ArgoCD RBAC | approver records |
| No vulnerability assessment cadence | 2 | G1–G3 on every build + scheduled scans | scan history |
| Weak audit trail | 2 | G9 WORM store | immutable records |
| No rollback / BCP testing | 2 | auto-rollback + quarterly game-days | rollback logs |
| Third-party/licence risk | 1 | SBOM + G4 | SBOM archive |
| Encryption gaps | 1 | TLS1.3 policy, KMS | policy results |
| Manual DB changes | 1 | governed expand-contract | migration records |
| **Total** | **17** | | |

## 6. Rego policy samples (6 files) & tests
`no-privileged-containers.rego`, `require-resource-limits.rego`, `require-tls-and-no-latest.rego`, `segregation-of-duties.rego` (+ `sod_test.rego`), `deployment-window.rego`, `require-attestations.rego`; Kyverno: `kyverno-verify-images.yaml`, `kyverno-require-labels-limits.yaml`.
**Validation status:** YAML policies parse; Rego written to OPA v1 syntax — run `opa test --ignore='*.yaml' pipeline/policies -v` and `opa check --ignore='*.yaml' pipeline/policies` (Day 13 checklist).
