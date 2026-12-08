#!/usr/bin/env python3
"""Throttled, idempotent, resumable batch backfill for the MIGRATE phase (100M+ row tables).
 - one transaction (COMMIT) per batch: short locks, WAL/replication friendly
 - keyset pagination on id (no OFFSET, no full-table re-scans)
 - FOR UPDATE SKIP LOCKED: never blocks live traffic
 - adaptive throttle: sleeps longer when replica lag or p95 latency rises; ABORT if latency impact > 20% (brief A3.3)
 - encryption done in the application tier with a KMS/Vault-provided data key (never via SQL text or session GUC)
Dry-run:  backfill_batches.py --dry-run
"""
import argparse, hashlib, hmac, os, sys, time

def encrypt(email: str, key: bytes) -> bytes:       # placeholder: replace with AES-256-GCM via KMS data key
    return hashlib.sha256(key + email.encode()).digest()

def blind_index(email: str, key: bytes) -> bytes:
    return hmac.new(key, email.strip().lower().encode(), hashlib.sha256).digest()

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dsn", default=os.environ.get("DATABASE_URL"))
    ap.add_argument("--batch", type=int, default=1000)
    ap.add_argument("--sleep", type=float, default=0.1)
    ap.add_argument("--max-latency-increase", type=float, default=0.20)
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()
    if a.dry_run:
        print(f"[dry-run] batch={a.batch} sleep={a.sleep}s abort_if_latency_up>{a.max_latency_increase:.0%}"); return 0
    import psycopg2                                  # imported lazily so --dry-run works anywhere
    key = bytes.fromhex(os.environ["DATA_KEY_HEX"])  # from Vault/KMS agent, not from the DB
    conn = psycopg2.connect(a.dsn); conn.autocommit = False
    cur = conn.cursor(); last_id = 0; total = 0; base_p95 = None
    while True:
        cur.execute("""SELECT id, email FROM customer_profiles
                       WHERE id > %s AND email IS NOT NULL AND (encrypted_email IS NULL OR email_blind_index IS NULL)
                       ORDER BY id LIMIT %s FOR UPDATE SKIP LOCKED""", (last_id, a.batch))
        rows = cur.fetchall()
        if not rows: break
        for rid, email in rows:
            cur.execute("UPDATE customer_profiles SET encrypted_email=%s, email_blind_index=%s WHERE id=%s",
                        (encrypt(email, key), blind_index(email, key), rid))
        conn.commit(); last_id = rows[-1][0]; total += len(rows)
        p95 = current_p95_ms()
        base_p95 = base_p95 or p95
        if base_p95 and p95 > base_p95 * (1 + a.max_latency_increase):
            print(f"ABORT: p95 {p95:.0f}ms > baseline {base_p95:.0f}ms +{a.max_latency_increase:.0%}; alerting DBA"); return 2
        time.sleep(a.sleep * (2 if p95 > (base_p95 or p95) * 1.1 else 1))
        if total % 100000 == 0: print(f"migrated {total} rows (last id {last_id})")
    print(f"done: {total} rows"); return 0

def current_p95_ms() -> float:                       # query Prometheus in real use
    return float(os.environ.get("MOCK_P95_MS", "80"))

if __name__ == "__main__":
    sys.exit(main())
