# Stage 5 — Integration & Contract Testing
> **Built by Aqib Ayoub Najar** · Track: DevOps & Cloud Engineer

| Field | Specification |
|---|---|
| Tool & version | Testcontainers, Pact Broker (can-i-deploy), k6 (perf), ephemeral namespace `it-<runid>` |
| Inputs | Staging deployment of candidate |
| Outputs | Test report, Pact verification, perf baseline |
| Configuration | Ephemeral ns with PostgreSQL 16 + Redis 7 + RabbitMQ 3.13 seeded from synthetic data; API backward-compat check (openapi-diff); perf at 2x expected load |
| Thresholds / quality gate | All tests pass; consumer contracts verified; p99 <500 ms at 2x load; no >10% regression vs baseline |
| Failure mode & remediation | Block; failing contract blocks both provider and consumer release |
| Retry / skip logic | 1 retry for infra flake; no skip |
| SLA target | 12 min |
| Compliance mapping | RBI 4.2; PCI 6.2 |
| Parallelism | Parallel with DAST and perf |
