# Stage 7 — Policy & Compliance Gates
> **Built by Aqib Ayoub Najar** · Track: DevOps & Cloud Engineer

| Field | Specification |
|---|---|
| Tool & version | OPA + Conftest, Kyverno 1.12+, Checkov 3.x, Cosign verify |
| Inputs | All prior attestations, manifests, rendered Helm, approval records |
| Outputs | `gate-decision.json` (audit schema) + signed attestation `staging-verified` |
| Configuration | Rego: no privileged containers, limits required, non-root, TLS ≥1.2 internal/1.3 external, approvals (SoD), blackout window, image signed by NovaPay key. Kyverno verifyImages at admission |
| Thresholds / quality gate | All policies pass; approver set ∩ author = ∅; RM ≠ SRE Lead |
| Failure mode & remediation | Block deployment; dual-approval override (CISO + Head Compliance) time-boxed 24 h |
| Retry / skip logic | No retry; deterministic |
| SLA target | 3 min |
| Compliance mapping | RBI 4.2, 4.3, 5.4, 6.1; PCI 6.5, 10.2 |
| Parallelism | Single gate |
