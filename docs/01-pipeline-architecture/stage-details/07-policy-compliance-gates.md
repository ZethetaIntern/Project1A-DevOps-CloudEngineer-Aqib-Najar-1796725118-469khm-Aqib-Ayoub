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

## Architecture & Controls
- **Policy-as-Code Enforcement (OPA Rego v1):** Evaluates rendered Helm manifests, image attestations, approval records, and blackout windows before promotion:
  - [`no-privileged-containers.rego`](../../../pipeline/policies/no-privileged-containers.rego) & [`require-resource-limits.rego`](../../../pipeline/policies/require-resource-limits.rego): Enforce `runAsNonRoot`, `allowPrivilegeEscalation: false`, CPU/memory requests & limits across `containers`, `initContainers`, and `ephemeralContainers`.
  - [`require-tls-and-no-latest.rego`](../../../pipeline/policies/require-tls-and-no-latest.rego): Bans `:latest` tags and requires `TLSV1_3` on external Istio Gateways.
  - [`require-attestations.rego`](../../../pipeline/policies/require-attestations.rego): Blocks hotfixes or releases missing any required attestation (`sast-pass`, `sca-pass`, `dast-pass`, `sbom-cyclonedx`, `staging-verified`, `policy-gate-pass`).
  - [`segregation-of-duties.rego`](../../../pipeline/policies/segregation-of-duties.rego) (+ [`sod_test.rego`](../../../pipeline/policies/sod_test.rego)): Enforces `author != RM != SRE Lead`.
  - [`deployment-window.rego`](../../../pipeline/policies/deployment-window.rego) + [`deployment_window_check.py`](../../../pipeline/scripts/deployment_window_check.py): Enforces blackout calendar (salary days 1/7/15, month-end 28–31, major festivals, Friday >15:00 IST, peak UPI hours).
- **Cluster Admission Backstop (Kyverno):** [`kyverno-verify-images.yaml`](../../../pipeline/policies/kyverno-verify-images.yaml) and [`kyverno-require-labels-limits.yaml`](../../../pipeline/policies/kyverno-require-labels-limits.yaml) re-verify Cosign signatures and pod hardening inside Kubernetes itself so even direct `kubectl` attempts cannot bypass CI gates.
- **Local Verification:** Executed `opa test --ignore='*.yaml' pipeline/policies -v` (`4/4 PASS`, [`02-opa-policy-tests.png`](../../../evidence/screenshots/02-opa-policy-tests.png)) and `helm lint` (`0 failed`, [`05-helm-lint.png`](../../../evidence/screenshots/05-helm-lint.png)).

## Failure Modes & Remediation
1. **Policy violation (missing limit, `:latest` tag, or SoD breach):** Pipeline halts deterministically; engineer fixes the Helm/Terraform manifest or obtains an independent second approver.
2. **Blackout window active:** Deployment defers to the next approved window unless dual-approved emergency override (CISO + Head of Compliance, `24h` expiry) is recorded.

## Audit Evidence & Cross-References
- Writes a SHA-256 hash-chained record via [`emit-audit-record.sh`](../../../pipeline/scripts/emit-audit-record.sh) conforming to [`audit-record.schema.json`](../../03-compliance-gates/audit-record.schema.json) into the KMS-encrypted WORM S3 bucket.
- Next stage: [Stage 8 — Deployment & Verification](08-deployment-verification.md).
