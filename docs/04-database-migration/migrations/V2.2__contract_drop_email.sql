-- CONTRACT phase — FORWARD-ONLY. Separate deployment, own approval gate (DBA + Release Manager + Compliance).
-- Preconditions (checked by CI against pre-prod AND a production read-replica count):
--   1. Every service is on app version >= 2.0 reading encrypted_email only (compat matrix state S3)
--   2. Zero reads of customer_profiles.email in pg_stat_statements for 7 days
--   3. Verified, restorable backup / PITR marker taken < 1 h ago
SET LOCAL lock_timeout = '3s';
ALTER TABLE customer_profiles DROP COLUMN email;      -- irreversible; restore from PITR only
INSERT INTO schema_audit_log (migration_id, description, executed_by, phase, executed_at)
VALUES ('V2.2', 'Drop legacy email column', current_user, 'CONTRACT', now());
