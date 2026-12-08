-- flyway:executeInTransaction=false
-- CREATE INDEX CONCURRENTLY cannot run inside a transaction block (brief's V2.0 would fail under Flyway's default).
-- Index the BLIND INDEX, not the ciphertext: AEAD ciphertext is non-deterministic, so an equality index on it is useless.
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_customer_email_blind ON customer_profiles (email_blind_index);
-- If this fails midway PostgreSQL leaves an INVALID index: check `\d customer_profiles`, DROP INDEX CONCURRENTLY, retry.
