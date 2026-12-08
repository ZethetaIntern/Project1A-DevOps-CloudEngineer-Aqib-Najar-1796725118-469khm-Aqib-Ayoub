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
