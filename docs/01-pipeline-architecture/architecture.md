# Deliverable 1 — Pipeline Architecture (NovaPay Digital Bank)

> **Built by Aqib Ayoub Najar** · Track: DevOps & Cloud Engineer

## 1. Design principles
1. **Same artefact, different config** — one signed image promoted dev → staging → pre-prod → prod ([Deliverable 5](../05-environment-promotion/environment-promotion.md)).
2. **Gates are blocking, with a formal exception path** — never advisory ([Deliverable 3](../03-compliance-gates/compliance-gates.md)).
3. **Parallel where independent** — security scans fan out after the build.
4. **Every run emits evidence** — immutable audit record per commit ([audit schema](../03-compliance-gates/audit-record.schema.json)).
5. **Rollback is independent of the deploy path** (Cloudflare 2019 lesson) — [Deliverable 6](../06-rollback-specification/rollback-specification.md).
6. **Trunk-based development**, branches < 24 h, signed commits, 2 reviewers for payment-critical paths.

## 2. The 8 canonical stages
| # | Stage | Tooling | Blocking gate | Target time |
|---|---|---|---|---|
| 1 | Source control & trigger | GitHub Enterprise, signed commits, branch protection, gitleaks | Unsigned commit / secret detected / <2 approvals → block | 2 min |
| 2 | Build & unit test | Gradle, JaCoCo, multi-stage Docker (BuildKit cache) | Unit 100% pass; coverage ≥80% line / ≥70% branch | 8 min |
| 3 | SAST | SonarQube (banking profile) | 0 Critical, ≤2 High, debt ratio ≤5% new code | 6 min |
| 4 | Dependency & container scan | Trivy, Syft (CycloneDX SBOM), FOSSA/Scancode | 0 Critical CVE; High w/ CVSS>8.0 blocks; no GPL/AGPL/SSPL | 9 min (image build+scan) |
| 5 | Integration & contract tests | Ephemeral namespace, Testcontainers, Pact, perf baseline | All pass; p99 <500 ms @2× load | 12 min |
| 6 | DAST | OWASP ZAP (API + authenticated) | 0 Critical/High (OWASP Top 10) | 12 min |
| 7 | Policy & compliance gates | OPA/Conftest, Kyverno, Checkov, Cosign verify, SoD check | All policies pass; image signed; approvers ≠ author | 3 min |
| 8 | Deploy & verify | ArgoCD (gated), Istio, canary analysis, smoke + synthetics | SLO checks in each phase; auto-rollback | 6 + 25 + 5 min |

Plus cross-cutting: IaC scan (Checkov) on every Terraform/Helm change, SBOM attestation, Cosign signature + provenance (SLSA-style), blackout-calendar check ([Deliverable 5](../05-environment-promotion/environment-promotion.md)).

## 3. End-to-end flow (diagram)
Source: [`diagrams/pipeline.mmd`](diagrams/pipeline.mmd) · Draw.io: [`diagrams/pipeline-architecture.drawio`](diagrams/pipeline-architecture.drawio) · Image: [`diagrams/pipeline-architecture.png`](diagrams/pipeline-architecture.png)

![Pipeline](diagrams/pipeline-architecture.png)

```mermaid
flowchart LR
  A[1 Source<br/>signed commit, secrets, review] --> B[2 Build + unit<br/>8m]
  A --> G[gitleaks 2m]
  B --> C1[Image build + Cosign 4m]
  B --> C2[3 SAST 6m]
  B --> C4[Licence 2m]
  B --> C5[Checkov IaC 2m]
  C1 --> C3[4 Trivy + SBOM 5m]
  C2 & C3 & C4 & C5 & G --> D[Deploy staging 5m]
  D --> E1[5 Integration + contract 10m]
  D --> E2[6 DAST 12m]
  D --> E3[Perf @2x 12m]
  E1 & E2 & E3 --> P[7 Policy gate 3m]
  P --> TL{Tech Lead 5m}
  TL --> PP[Pre-prod verify 8m]
  PP --> RM{RM + SRE Lead 10m}
  RM --> PR[8 Prod green + smoke 6m]
  PR --> CAN[Canary 1-2% → 5-10% → 25-50% 25m]
  CAN --> FULL[100% + verify 5m]
  CAN -. SLO breach .-> RB[Auto rollback <60s]
  FULL -. 24h bake .-> OK[Stable]
```

## 4. Timing model (Deployment Velocity Audit)
Critical path (standard change profile):

| Segment | Start→End (min) |
|---|---|
| Stage 1 source verify | 0→2 |
| Stage 2 build+unit (gitleaks parallel) | 2→10 |
| Stages 3/4 + licence + IaC (parallel; critical path = image build 4 + Trivy 5) | 10→19 |
| Deploy staging | 19→24 |
| Stage 5 integration ∥ Stage 6 DAST ∥ perf (critical = 12) | 24→36 |
| Stage 7 policy gate | 36→39 |
| Tech Lead approval (pre-notified at minute 24, SLA 5 min after gate) | 39→44 |
| Pre-prod deploy + compliance verification | 44→52 |
| Dual approval RM + SRE Lead (SLA 10 min) | 52→62 |
| Prod green deploy + smoke | 62→68 |
| Canary 1–2% (5) → 5–10% (8) → 25–50% (12) | 68→93 |
| 100% cutover + verification | 93→98 |
| **Total commit → 100% traffic** | **≈98 min (< 120 target)** |

Velocity-audit self-score inputs:
| Metric | Design value | Basis |
|---|---|---|
| Commit→prod | ~98 min | table above |
| Parallelisation | **11 of 20 jobs (55%)** run concurrently with ≥1 other job | gitleaks, build, image, SAST, SCA, licence, Checkov, integration, DAST, perf, Tech-Lead approval |
| Developer feedback loop | **≈8 min** (PR fast path: lint, build, unit, gitleaks, incremental SAST) | PR workflow |
| Automated vs manual | ≥96% (2 human approvals out of ~50 pipeline steps) | |
| Rollback execution | **<60 s** auto (Category A); full verified <2 min | [D6](../06-rollback-specification/rollback-specification.md) |

**Caveat (be honest in the TRC):** timings are design estimates assuming warm caches and autoscaled runners; they must be re-measured from real runs (DORA lead-time dashboard).

**High-risk profile** (DB *contract* phase, auth/payment-core changes, first release after >5 days freeze): full canary 15/30/60 min + 24 h bake; intentionally >2 h; requires CAB.

## 5. Branching & hotfix path
- Trunk-based; short-lived branches; PR required; CODEOWNERS for payment modules; signed commits (SSH/GPG) verified in Stage 1.
- **Hotfix**: `hotfix/*` branch → same pipeline with *expedited profile*: skips pre-prod UAT sign-off only (replaced by CISO+RM emergency approval, auto-expires 24 h, retro-review in 2 business days). **Cannot skip** SAST, SCA, DAST-lite, signing, policy gate, or canary. Staging skip is technically impossible: the prod admission controller rejects any image lacking a `staging-verified` attestation.

## 6. Versioning & provenance
`MAJOR.MINOR.PATCH+<gitsha7>.<yyyymmddHHMM>.<runid>`; images tagged `semver` + `git-sha`; never `latest`. Cosign signs image; attestations: SBOM (CycloneDX), SAST/DAST/SCA pass results, `staging-verified`. Kyverno `verifyImages` enforces at admission.

## 7. Reusable workflows (10+ microservices)
Stages are implemented once in `reusable-*.yml`; each service calls them with a service config ([`ci-pipeline.yml`](../../pipeline/.github/workflows/ci-pipeline.yml), [`reusable-sast.yml`](../../pipeline/.github/workflows/reusable-sast.yml), [`cd-pipeline.yml`](../../pipeline/.github/workflows/cd-pipeline.yml)).

## 8. Failure paths (not only happy path)
| Stage | Failure | Behaviour |
|---|---|---|
| 1 | unsigned commit / secret | Fail fast, notify author, no retry |
| 2 | flaky unit test | one auto-retry for tests tagged `@flaky` only; tracked in flaky-test metric |
| 3 | Sonar gate fail | block, auto-ticket, CISO exception ≤24 h |
| 4 | CVE found | block per policy; 72 h remediation window for non-critical |
| 5 | contract break | block consumer-provider deploy; Pact "can-i-deploy" |
| 6 | DAST finding | block; false-positive triage workflow with expiry |
| 7 | policy deny | block; dual-approval override (time-boxed, audited) |
| 8 | SLO breach | Category A/B/C rollback ([D6](../06-rollback-specification/rollback-specification.md)) |

## 9. How this answers the "Knight Capital" scenario
See [case-study-designs.md](../case-study-designs.md#1-knight-capital--fleet-verification-step).

Stage details: [`stage-details/`](stage-details/).
