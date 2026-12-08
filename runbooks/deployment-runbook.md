# NovaPay Production Deployment Runbook (3 AM standard)

> **Built by Aqib Ayoub Najar** · Track: DevOps & Cloud Engineer

**Audience:** on-call SRE with minimal context. **Rule:** if any step's expected result is not met → go to *Decision tree* and do not continue.
Owner: SRE Lead · Reviewed/signed by SRE Lead before each release: ☐ (name/date) · Related: [Rollback spec](../docs/06-rollback-specification/rollback-specification.md), [Incident playbook](incident-playbook.md)

## A. Pre-deployment checklist (8 items — each needs evidence attached to the change record)
| # | Check | Evidence |
|---|---|---|
| 1 | Change record exists (CHG-id), risk class set (standard / high-risk / hotfix) | change ticket link |
| 2 | CI/CD run green: all gates G1–G9 pass; no active exceptions expiring in 24 h | pipeline run URL + audit records |
| 3 | Image digest signed; `staging-verified` attestation present | `cosign verify` output |
| 4 | Approvals: Tech Lead ✔, Release Manager ✔, SRE Lead ✔ — three distinct people, none the author | approval records |
| 5 | Deployment window OK (not blackout/peak; perf test fresh if ≤48 h to high-traffic day) | `deployment_window_check.py` exit 0 (or 2 + perf report) |
| 6 | DB migration phase identified; compat matrix state OK; PITR marker if CONTRACT | migration ticket |
| 7 | On-call engineer confirmed & briefed; rollback owner named; comms channel open | roster screenshot |
| 8 | Dashboards open: Engineering dashboard, error-budget panel; baseline noted (5xx, p99, success rate) | screenshot |

## B. Execution (standard canary)
| Step | Action | Expected result | If not → |
|---|---|---|---|
| 1 | Announce in #deploys: "Starting CHG-xxx v1.5.0" | message posted | — |
| 2 | Trigger `production` job (GitHub Actions → *NovaPay CD Pipeline* → approve) | job running | D1 |
| 3 | Pre-prod fleet check passes (`verify_fleet_version.sh`) | "OK: all pods on sha256:…" | D2 |
| 4 | Green/canary pods Ready; smoke + synthetic payment pass | all checks ✔ | D2 |
| 5 | Phase 1: 1–2% (5 min). Watch: 5xx <0.1%, p99 <200 ms | analysis verdict PROMOTE | auto-rollback, D3 |
| 6 | Phase 2: 5–10% (8 min): 5xx <0.05%, no critical alerts | PROMOTE | auto-rollback, D3 |
| 7 | Phase 3: 25–50% (12 min): SLOs met | PROMOTE | auto-rollback, D3 |
| 8 | 100% + fleet verification | single digest/config hash | D2 |
| 9 | Post-deploy verification (section C) | all green | D3 |
| 10 | Close change as "implemented", announce, start 24 h bake (rollback stays armed) | | |

### Decision tree
- **D1 job not starting / approval stuck** → check approvers' roles; do NOT bypass SoD; escalate to Release Manager.
- **D2 version/health mismatch** → run `rollback.sh <ns> payments-api fleet-mismatch`; page SRE Lead; open SEV-2.
- **D3 any SLO breach / alert** → Category A already auto-rolled back: confirm traffic 100% stable, go to playbook. Category B: acknowledge within 10 min or auto-rollback; Category C: Tech Lead + SRE decide.
- **Unsure?** Roll back. A rollback is cheap (<60 s) and always safe.

## C. Post-deployment verification
| Check | Command / panel | Expected |
|---|---|---|
| Fleet consistency | `./pipeline/scripts/verify_fleet_version.sh novapay-prod payments-api <digest>` | exit 0 |
| Smoke | `./gradlew smokeTest -Penv=prod` | all pass |
| Synthetic UPI txn | Grafana Synthetic Monitoring | success ✔, <2 s |
| 5xx / p99 / success rate | Engineering dashboard | within ±5% of baseline |
| Queue depth, DB pool | RabbitMQ & pgBouncer panels | no growth, waiting=0 |
| Audit record | WORM bucket | deployment record present |

## D. Manual rollback (any time)
```
./pipeline/scripts/rollback.sh novapay-prod payments-api "<reason>"
./pipeline/scripts/verify_fleet_version.sh novapay-prod payments-api <previous-digest>
```
Then post in #incidents and follow the [incident playbook](incident-playbook.md).
