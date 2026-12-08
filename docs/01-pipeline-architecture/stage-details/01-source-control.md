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
| Parallelism | Parallel with build (gitleaks) |
