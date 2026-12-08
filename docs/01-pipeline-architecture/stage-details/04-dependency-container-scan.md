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
