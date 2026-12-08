# Stage 4 — Dependency & Container Scanning
> **Built by Aqib Ayoub Najar** · Track: DevOps & Cloud Engineer

| Field | Specification |
|---|---|
| Tool & version | Trivy 0.5x, Syft (CycloneDX 1.5), FOSSA/Scancode, Cosign 2.x |
| Inputs | Image digest, lock files |
| Outputs | SBOM, vulnerability report, licence report, signature + attestations |
| Configuration | Base image allow-list (Artifactory-proxied, pinned by digest); scan OS + app layers; VEX supported for justified suppressions |
| Thresholds / quality gate | Critical (CVSS ≥9.0) = block; High blocks if CVSS>8.0 or in CISA KEV / EPSS>0.5; other High → 72 h remediation ticket; licence: no GPL/AGPL/SSPL |
| Failure mode & remediation | Block; patch/bump base image; exception needs risk acceptance |
| Retry / skip logic | Retry on DB-update failure x2 (cached DB allowed ≤24 h old) |
| SLA target | 9 min (image build 4 + scan 5) |
| Compliance mapping | RBI 5.1, 7.2 (third-party risk); PCI 6.3 |
| Parallelism | Licence + IaC scans parallel |

## Architecture & Controls
- **Supply Chain Integrity & Signing:** Built container images are pushed to NovaPay's private registry by immutable digest and immediately signed using **Cosign** (`cosign sign`), followed by **Syft** CycloneDX SBOM generation attached as a signed OCI attestation (`cosign attest --type cyclonedx`).
- **Two-Tier Vulnerability Policy:** Enforced via [`trivy-policy.sh`](../../../pipeline/scripts/trivy-policy.sh) (resolving the brief's CVSS inconsistency documented in [`ERRATA.md`](../../../ERRATA.md)):
  - **CRITICAL (`CVSS >= 9.0`):** Always hard-blocks the pipeline.
  - **HIGH (`CVSS 7.0–8.9`):** Hard-blocks if `CVSS > 8.0`, listed in CISA KEV, or `EPSS > 0.5`; remaining High CVEs emit a warning and auto-create a mandatory `72-hour` SLA remediation ticket.
- **Third-Party Licence Gate:** [`licence-gate.sh`](../../../pipeline/scripts/licence-gate.sh) blocks copyleft licences (`GPL`, `AGPL`, `SSPL`) to prevent proprietary banking IP contamination (`RBI Section 7.2`).
- **Local Verification:** Trivy IaC/config validation (`trivy config --skip-dirs "**/.terraform" pipeline/`) was executed locally with `0 Critical / 0 High` findings in NovaPay manifests ([evidence](../../../evidence/screenshots/04-trivy-iac-summary.png)).

## Failure Modes & Remediation
1. **Critical/blocking High CVE:** Developer bumps the vulnerable library in `gradle.lockfile` or updates the pinned distroless/JRE base image digest in Artifactory.
2. **Prohibited licence detected:** Replace dependency with an Apache-2.0 / MIT / BSD alternative or obtain formal Legal + CISO sign-off before re-running.
3. **Vulnerability DB mirror unavailable:** Retries twice; falls back to cached vulnerability DB only if `< 24 hours` old.

## Audit Evidence & Cross-References
- Emits `sbom.cdx.json` attestation, Trivy JSON/SARIF report, Cosign signature, and `sca-pass` attestation verified later by [Kyverno `verifyImages`](../../../pipeline/policies/kyverno-verify-images.yaml).
- Downstream stage: [Stage 5 — Integration & Contract Testing](05-integration-contract-testing.md).
