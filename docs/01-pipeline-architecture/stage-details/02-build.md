# Stage 2 — Build & Compilation
> **Built by Aqib Ayoub Najar** · Track: DevOps & Cloud Engineer

| Field | Specification |
|---|---|
| Tool & version | Gradle 8.x, JDK 21 (Temurin), Docker BuildKit, JaCoCo |
| Inputs | Verified commit |
| Outputs | Jar, test + coverage reports, version string |
| Configuration | Lock files enforced (`--write-locks` forbidden in CI), build matrix JDK21 x linux/amd64 (arm64 nightly only), layer cache via registry, SemVer `+sha.timestamp.runid` |
| Thresholds / quality gate | Unit 100% pass; coverage ≥80% line, ≥70% branch |
| Failure mode & remediation | Failing test → block; coverage drop → block + PR comment |
| Retry / skip logic | 1 retry only for tests tagged `@flaky` (tracked); no skip |
| SLA target | 8 min |
| Compliance mapping | PCI 6.2.3 (code review/testing), 6.5 |
| Parallelism | Test sharding across 4 runners |

## Architecture & Controls
- **Deterministic Build Inputs:** Gradle dependency verification and lockfiles (`gradle.lockfile`) are enforced so builds are reproducible and immune to silent upstream dependency substitution.
- **Test Execution & Coverage Gate:** `./gradlew build test jacocoTestReport` runs unit tests across 4 parallel test shards. [`check-coverage.sh`](../../../pipeline/scripts/check-coverage.sh) parses the JaCoCo XML report and blocks the build if line coverage falls below `80%` or branch coverage falls below `70%`.
- **Artefact Versioning & Immutability:** Every build produces a single immutable container image tagged with SemVer + build metadata (`MAJOR.MINOR.PATCH+<git-sha>.<timestamp>.<run_id>`) and referenced strictly by its `@sha256:` digest through Staging, Pre-Prod, and Production ("same artefact, different config"). Use of `:latest` is banned by [OPA policy](../../../pipeline/policies/require-tls-and-no-latest.rego).
- **Fast Developer Feedback Loop:** On Pull Requests, incremental Gradle build caching and BuildKit layer caching keep feedback under `~8 minutes`.

## Failure Modes & Remediation
1. **Unit test failure:** Build fails immediately; developer inspects JUnit XML artefacts in GitHub Actions and fixes the regression locally before pushing.
2. **Coverage below threshold (`<80%` line or `<70%` branch):** Pipeline blocks and posts a coverage delta comment on the PR; developer adds targeted unit tests for uncovered payment/error branches.
3. **Flaky test detected (`@flaky`):** Allowed at most 1 automatic retry and automatically logged to the DORA/CI observability pipeline (`flaky_test_rate`) for sprint quarantine/remediation.

## Audit Evidence & Cross-References
- Produces `jacocoTestReport.xml`, JUnit test summaries, immutable image `@sha256` digest, and SemVer metadata linked to the commit SHA in [`ci-pipeline.yml`](../../../pipeline/.github/workflows/ci-pipeline.yml).
- Downstream stage: [Stage 3 — Static Analysis (SAST)](03-sast.md) & [Stage 4 — Dependency & Container Scanning](04-dependency-container-scan.md).
