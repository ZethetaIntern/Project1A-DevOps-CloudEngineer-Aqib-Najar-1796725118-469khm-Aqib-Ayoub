-- MIGRATE phase is NOT executed as one SQL transaction (the brief's single DO $$ loop held locks for the entire
-- backfill, committed nothing per batch, and made pg_sleep pointless).
-- Run: python3 pipeline/scripts/backfill_batches.py  (commit per batch, throttle, p95-latency abort, idempotent, resumable)
-- This file only records the phase and verifies completeness at the end.
INSERT INTO schema_audit_log (migration_id, description, executed_by, phase, executed_at)
VALUES ('V2.1', 'Backfill encrypted_email via external batch job', current_user, 'MIGRATE', now());
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM customer_profiles WHERE email IS NOT NULL AND (encrypted_email IS NULL OR email_blind_index IS NULL)) THEN
    RAISE EXCEPTION 'Backfill incomplete: rows with email but missing encrypted_email/blind index';
  END IF;
END $$;
