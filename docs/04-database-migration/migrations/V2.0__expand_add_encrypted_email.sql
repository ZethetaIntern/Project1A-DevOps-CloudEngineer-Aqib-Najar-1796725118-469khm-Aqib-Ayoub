-- EXPAND phase (transactional part). Backward compatible: App V(N-1) ignores the new columns.
-- Corrected vs the brief: the index is created in its OWN non-transactional file (V2.0.1).
ALTER TABLE customer_profiles ADD COLUMN IF NOT EXISTS encrypted_email BYTEA;          -- AES-GCM ciphertext (app-side/KMS)
ALTER TABLE customer_profiles ADD COLUMN IF NOT EXISTS email_blind_index BYTEA;        -- HMAC-SHA256(normalised email) for equality lookup
-- NULLable, no default => metadata-only change in PostgreSQL 11+ (no table rewrite, brief ACCESS EXCLUSIVE lock)
SET LOCAL lock_timeout = '3s';   -- fail fast instead of queueing behind a long transaction and blocking all traffic

INSERT INTO schema_audit_log (migration_id, description, executed_by, phase, executed_at)
VALUES ('V2.0', 'Add encrypted_email + email_blind_index columns', current_user, 'EXPAND', now());
-- Do NOT drop the old email column yet (CONTRACT = V2.2, separate deployment + approval gate).
