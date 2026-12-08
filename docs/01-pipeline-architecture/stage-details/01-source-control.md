# Stage 1 — Source Control & Trigger
> **Built by Aqib Ayoub Najar** · Track: DevOps & Cloud Engineer

| Field | Specification |
|---|---|
| Tool & version | GitHub Enterprise Server 3.x; gitleaks 8.x; CODEOWNERS; commit-signature verification action |
| Inputs | Push / PR / tag webhook |
| Outputs | Verified commit SHA, PR metadata, `evidence/commit.json` |
| Configuration | Branch protection on `main`: PR required, 2 approvals for `payments/**` (1 otherwise), signed commits (SSH/GPG), linear history, no force-push, status checks required. Path filters for monorepo (`services/<svc>/**`). Trunk-based; branches <24 h. |
| Thresholds / quality gate | Unsigned commit = fail; secret found = fail; fewer than required approvals = merge blocked |
| Failure mode & remediation | Developer fixes/re-signs; secrets rotated immediately and history scrubbed |
| Retry / skip logic | No retry; no skip. Hotfix uses same stage |
| SLA target | 2 min (fast-fail) |
| Compliance mapping | RBI 4.2 (change mgmt), 4.3 (SoD – author≠approver); PCI 6.2, 6.5 |
| Parallelism | Parallel with build (`gitleaks`) |

## Architecture & Controls
- **Trunk-Based Development:** Feature branches live for `< 24 hours` and merge exclusively to `main` through protected Pull Requests. Long-lived release branches (`release/*`) are restricted to emergency patches and still invoke the identical CI/CD stages.
- **Cryptographic Provenance:** Every commit on `main` must carry a verified GPG or SSH signature checked both by GitHub branch protection and by [`verify-signed-commits.sh`](../../../pipeline/scripts/verify-signed-commits.sh) inside [`ci-pipeline.yml`](../../../pipeline/.github/workflows/ci-pipeline.yml).
- **Segregation of Duties (SoD):** `CODEOWNERS` enforces domain-specific review (2 reviewers for `payments/**` and database migrations). GitHub prevents PR authors from approving their own PRs; downstream [OPA SoD policy](../../../pipeline/policies/segregation-of-duties.rego) re-verifies author ≠ Release Manager ≠ SRE Lead.
- **Secret Prevention:** `gitleaks` scans the full PR diff in parallel with the initial Gradle build so leaked API keys, database URLs, or Vault tokens fail the pipeline within 2 minutes.

## Failure Modes & Remediation
1. **Unsigned commit detected:** Pipeline exits non-zero; developer configures `git config commit.gpgsign true` (GPG or SSH signing key), amends/rebases the commit (`git rebase --exec 'git commit --amend --no-edit -n -S'`), and force-pushes to the PR branch.
2. **Secret detected by `gitleaks`:** Build is halted immediately; Security/On-call rotates the exposed credential in HashiCorp Vault, purges it from branch history, and documents the rotation in the change record.
3. **Insufficient approvals or self-approval:** GitHub blocks merge; for emergency hotfixes, an expedited reviewer from the on-call roster provides independent review without bypassing Stage 1.

## Audit Evidence & Cross-References
- Emits signed commit SHA, signer identity, PR approver list, and `gitleaks` SARIF status into the Stage 7 audit record ([`audit-record.schema.json`](../../03-compliance-gates/audit-record.schema.json)).
- Downstream stage: [Stage 2 — Build & Compilation](02-build.md) · Governance: [Compliance Gates](../../03-compliance-gates/compliance-gates.md).
