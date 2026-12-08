# ERRATA — Deliberate Errors & Other Findings

The brief (Section A8) states there are exactly three deliberate errors (one each in Part A, C, D).

## A. The three deliberate errors

### Error 1 — Part A (Section A4.2 table, also repeated in Day 1 of Part D)
- **Stated:** PCI-DSS v4.0 Requirement **11.3** = "Penetration Testing".
- **Correct:** Req **11.3** is *vulnerability scanning* (internal/external scans, rescans). **Penetration testing is Req 11.4**.
- **Fix applied:** all mappings in this repo cite **11.3 (vulnerability scans → Trivy/DAST scheduled scans)** and **11.4 (penetration testing → periodic external pen test + DAST evidence)**.
- **Confidence:** high.

### Error 2 — Part D (Day 6)
- **Stated:** "Study gh-ost **trigger-based** replication approach."
- **Correct:** **gh-ost is triggerless** — it tails the MySQL binary log. The trigger-based tool is **pt-online-schema-change**. Also gh-ost is MySQL-only; NovaPay runs **PostgreSQL 16**, so the relevant tool is **pgroll** (or native `CREATE INDEX CONCURRENTLY` + batched backfill).
- **Fix applied:** Deliverable 4 selects pgroll / native PostgreSQL patterns and explains gh-ost vs pt-osc only for contrast.
- **Confidence:** high.

### Error 3 — Part C (Case Study 3, Cloudflare, 2 July 2019)
- **Stated:** WAF rule dropped "approximately **50%** of global HTTP traffic" (the in-document note separately says the duration was 27 min, not 21).
- **Correct (to the best of my knowledge — VERIFY against Cloudflare's post-mortem "Details of the Cloudflare outage on July 2, 2019" before submitting):** the outage lasted ~**27 minutes** (that part of the note is right), but Cloudflare reported global traffic **dropped ~82%**, not ~50%.
- **Fix applied:** Deliverables cite 27 min and ~82% with a "verify" flag.
- **Confidence:** medium. The in-document NOTE about 21 vs 27 minutes looks like a decoy: 27 minutes is the accurate figure.
- **Also questionable in the same case:** "Rollback took 27 minutes – the deployment system itself was affected". Cloudflare ultimately used a *global kill switch* for the WAF managed rules; the root point (config pushed globally without canary, no independent rollback path) stands.

## B. Other inconsistencies in the brief (bonus observations)
| # | Where | Issue | Resolution used |
|---|---|---|---|
| B1 | A2.2 stage 4 vs A4.3 | Container gate: "block High if CVSS > 8.0" vs dependency gate "block if CVSS ≥ 9.0" | Two-tier policy: Critical (≥9.0) always blocks; High (7.0–8.9) blocks if CVSS > 8.0 or exploit known (KEV/EPSS); lower High → 72 h remediation ticket |
| B2 | D2 vs F | Repo root `DOC5A-CICD-Pipeline-[Name]` vs GitHub repo name `Project1A-DevOps&CloudEngineer-[First]-[Last]` | Local root dir follows D2; GitHub repository name follows Part F. **Confirm with mentor.** |
| B3 | D3 Day 12 vs A3.4 | Sample timeline "T+5m rollback initiated" but 5xx = 12% > 5% is a Category A trigger (<60 s auto) | Incident simulation shows auto-rollback at T+60 s; human actions are the escalation/communication layer |
| B4 | A5 vs Part A summary | Elite lead time "<1 h" vs project target "<2 h" | Design targets <2 h (hard) and reports <1 h as stretch for small changes |
| B5 | A1 | PCI-DSS v4.0 retired 31 Dec 2024 (v4.0.1 current); future-dated reqs mandatory 31 Mar 2025 | Mapping notes v4.0.1 |
| B6 | D3 Day 14 / D2 | "Attribution Blocks" and "5 reflection questions" referenced but never defined | Attribution note in `docs/AI_ATTRIBUTION.md`; 5 questions defined in `evidence/reflections.md` — **confirm with mentor** |
| B7 | A3.2 vs 2-hour target | Canary 15+30+60 min plus 24 h bake cannot fit under 2 h | Two canary profiles (standard compressed / high-risk full) — see Deliverable 2 |
| B8 | A4.1 | RBI "section numbers" (4.2, 4.3…) are scenario-specific labels, not the Master Direction's actual numbering | Mappings cite the scenario numbers *and* the underlying control theme; verify against the actual RBI text before real use |

## C. Bugs in the Appendix reference code (fixed in this repo)
| File | Bug | Fix |
|---|---|---|
| ci-pipeline.yml | `sonarqube-quality-gate-action@v1` is not a valid action; `trivy-action@master` is unpinned | Use `SonarSource/sonarqube-scan-action` + `sonarqube-quality-gate-action`, pinned by version/SHA; pin Trivy |
| ci-pipeline.yml | container-scan job has no image build/pull and no `exit-code` so it never blocks | Build → scan → `exit-code: 1` |
| ci-pipeline.yml | Blocks on all HIGH (contradicts CVSS policy) | Policy-driven (see B1) |
| V2.0 migration | `CREATE INDEX CONCURRENTLY` cannot run inside a transaction (Flyway default) | Separate file with `-- flyway:executeInTransaction=false` |
| V2.0 migration | Index on `pgp_sym_encrypt` output is useless (non-deterministic ciphertext) | Use blind index (HMAC of normalised email) column for lookups |
| V2.1 migration | Whole `DO $$` loop is ONE transaction: no per-batch commit, locks held for the whole backfill, `pg_sleep` pointless | Batched backfill driven externally (`backfill_batches.py`) with commit per batch, throttle, and abort on latency |
| V2.1 migration | Encryption key via `current_setting('app.encryption_key')` leaks into logs/session | App-side or KMS/Vault-sourced encryption; key never in SQL text |
| Rego | Legacy syntax; only `containers` (not `initContainers`) | `import rego.v1`, `deny contains msg if`, cover init + ephemeral containers |
| ArgoCD app | `automated` sync + `HEAD` on production bypasses dual approval | Manual/gated sync, pinned revision, `selfHeal` only for drift alerts |
