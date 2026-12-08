# Deliverable 4 — Zero-Downtime Database Migration (PostgreSQL 16)

> **Built by Aqib Ayoub Najar** · Track: DevOps & Cloud Engineer

Scripts: [`migrations/`](migrations/) · [`backfill_batches.py`](../../pipeline/scripts/backfill_batches.py). Example: encrypt customer email (`email` → `encrypted_email` + `email_blind_index`) on a **100M-row** `customer_profiles` table.

## 1. Pattern: expand → migrate → contract (each phase independently deployable & reversible, except contract)
| Phase | Script | What happens | Rollback |
|---|---|---|---|
| EXPAND | V2.0, V2.0.1 | Add nullable columns (metadata-only, `lock_timeout=3s`), build index `CONCURRENTLY` | `DROP COLUMN` / `DROP INDEX CONCURRENTLY` |
| MIGRATE | V2.1 + `backfill_batches.py` | Dual-write enabled in app v2.0; batch backfill old rows | Idempotent: stop & resume; rows already done are skipped |
| CONTRACT | V2.2 | Drop legacy column after all services migrated | **Forward-only**: restore from PITR/backup — hence its own deployment and approval gate |

### Application deployment sequence (aligned to the schema states)
1. Deploy schema S1 (expand). App v1 unaffected.
2. Deploy app v2 **dual-write** (writes both columns; reads old). 
3. Backfill (MIGRATE) → S2.
4. Switch app to **read new** (flag, canary 1→100%). Old column still written (safety).
5. Observe ≥7 days; zero reads of old column.
6. Stop writing old column (app v3) → S3.
7. CONTRACT migration → S4.

## 2. Version compatibility matrix (App V(N-1) vs V(N) against each schema state)
| Schema state | App v1 (reads/writes `email`) | App v2 (dual-write, read old) | App v2.1 (dual-write, read new) | App v3 (new only) |
|---|---|---|---|---|
| S0 original | ✅ | ❌ (columns missing) | ❌ | ❌ |
| S1 expanded (+cols) | ✅ ignores new cols | ✅ | ⚠ reads NULLs until backfill done → **blocked by flag** | ❌ |
| S2 backfilled | ✅ | ✅ | ✅ | ⚠ only if v1/v2 fully gone |
| S3 old col unused | ⚠ v1 must be gone | ✅ | ✅ | ✅ |
| S4 contracted (old col dropped) | ❌ | ❌ | ❌ (if it still selects `email`) | ✅ |
Rule enforced by CI (migration-compat job): *no schema state may break the currently-deployed app version or the immediately previous one* (covers blue-green rollback).

## 3. Tool selection (PostgreSQL 16)
| Option | Verdict |
|---|---|
| **Native PG** (`ADD COLUMN` nullable, `CREATE INDEX CONCURRENTLY`, batched backfill) | ✅ **Chosen** for additive changes |
| **pgroll** | ✅ Chosen for column type/constraint changes: creates versioned views so old & new app see their own schema; automatic backfill + rollback |
| gh-ost | ❌ MySQL only; **triggerless** (binlog-based) — see ERRATA #2 |
| pt-online-schema-change | ❌ MySQL only; trigger-based |
| `ALTER TYPE`/`SET NOT NULL` directly | ❌ rewrite/ACCESS EXCLUSIVE; use `NOT VALID` constraint + `VALIDATE CONSTRAINT` |

pgroll config sketch: `pgroll start 2.0_add_encrypted_email.json` → backfill runs → `pgroll complete` only after app rollout; `pgroll rollback` any time before complete.

## 4. Backfill strategy (100M+ rows)
| Parameter | Value | Reason |
|---|---|---|
| Batch size | 1,000 (adaptive 500–5,000) | short row locks, small WAL bursts |
| Pagination | keyset on `id` | no OFFSET scans |
| Commit | per batch | no long transactions, vacuum can proceed |
| Throttle | 100 ms sleep; ×2 if p95 +10% | protect OLTP traffic |
| Abort | p95 latency +20% over baseline, or replica lag >5 s | brief A3.3 abort rule; alerts DBA |
| Concurrency | 1 worker per 20M rows ID range (max 4) | |
| Window | off-peak (blackout calendar respected) | |
| Estimated time | 100M rows ÷ (≈1,000 rows / 0.25 s) ≈ **7 h** single worker; ≈2 h with 4 workers | estimate — measure in pre-prod with production-scale masked data |
| Verification | count of rows with email but NULL encrypted; sampled decrypt-equality (0.01%); checksum | |

## 5. Governance
- **DBA approval gate** for every migration PR (CODEOWNERS `database/**`); CONTRACT additionally needs Release Manager + Compliance.
- **Review checklist:** (1) lock level analysed (`lock_timeout`, `statement_timeout`); (2) backward compatible per matrix; (3) tested on pre-prod with production-scale masked data; (4) rollback tested; (5) index built concurrently; (6) no PII in logs; (7) PITR marker before CONTRACT; (8) audit-log insert.
- **ACID/banking:** no migration touches ledger tables without double-entry reconciliation check before/after; migrations never run inside the payment-peak windows ([blackout calendar](../../pipeline/scripts/blackout-calendar.yaml)).
- Replaces 2 AM manual maintenance windows — **zero downtime, any time outside peaks**.

## 6. Known Flyway/PG gotchas encoded here
`CREATE INDEX CONCURRENTLY` needs `executeInTransaction=false`; `lock_timeout` to avoid lock-queue pile-ups; `NOT NULL` via `CHECK ... NOT VALID` then `VALIDATE`; pgBouncer in transaction mode forbids session `SET` — use `SET LOCAL` inside the migration transaction.

**Validation status:** SQL reviewed manually; not executed against a live PostgreSQL in this environment. Backfill script dry-run only ([output](../../evidence/test-results/backfill-dryrun.txt)).
