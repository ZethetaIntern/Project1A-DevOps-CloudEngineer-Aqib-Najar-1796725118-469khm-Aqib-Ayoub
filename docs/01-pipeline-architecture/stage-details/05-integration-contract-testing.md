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

## Architecture & Controls
- **Isolated Ephemeral Testing:** Runs inside [`cd-pipeline.yml`](../../../pipeline/.github/workflows/cd-pipeline.yml) against an ephemeral namespace (`it-<runid>`) running production-matched versions of PostgreSQL 16, Redis 7 cluster, and RabbitMQ 3.13 seeded strictly with synthetic/anonymised data (`PCI-DSS Req 6.5.3` — zero live cardholder data in non-prod).
- **Consumer-Driven Contract Verification (Pact):** Executes `./gradlew integrationTest pactVerify` and checks `pact-broker can-i-deploy --pacticipant payments-api --version <sha> --to-environment staging`, ensuring API schema changes cannot break upstream UPI/ledger consumers or downstream settlement services.
- **Load & Latency Baseline (`k6`):** Simulates `2x` peak production transaction volume (`perf/load-2x.js`) and verifies results via [`assert-perf.sh`](../../../pipeline/scripts/assert-perf.sh) (`p99 < 500 ms`, no `>10%` latency regression vs baseline). Runs in parallel with Stage 6 (DAST) to preserve the `<2 hour` pipeline budget.

## Failure Modes & Remediation
1. **Pact contract mismatch:** Blocks both provider and consumer promotion; teams either restore backward compatibility (additive fields) or coordinate versioned API endpoints (`/v2/`).
2. **2× Load Test SLA breach (`p99 >= 500 ms`):** Identifies N+1 DB queries, missing indexes, or pgBouncer pool saturation before the build ever reaches Pre-Prod or Production (directly addressing the SBI YONO load-testing lesson).
3. **Ephemeral namespace provisioning flake:** Permits 1 automatic namespace teardown/retry before failing closed.

## Audit Evidence & Cross-References
- Emits JUnit integration logs, Pact verification matrix URL, and `k6` JSON latency summary bundled into the `staging-verified` Cosign attestation.
- Parallel stage: [Stage 6 — Dynamic Analysis (DAST)](06-dast.md) · Next stage: [Stage 7 — Policy & Compliance Gates](07-policy-compliance-gates.md).
