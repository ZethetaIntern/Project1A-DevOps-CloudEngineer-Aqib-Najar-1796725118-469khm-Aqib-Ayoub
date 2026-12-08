# Deliverable 2 — Zero-Downtime Deployment Strategies

> **Built by Aqib Ayoub Najar** · Track: DevOps & Cloud Engineer

Implements: [Helm chart](../../pipeline/helm/novapay/), [canary_analysis.py](../../pipeline/scripts/canary_analysis.py) (tests: [results](../../evidence/test-results/canary-analysis-tests.txt)), [rollback.sh](../../pipeline/scripts/rollback.sh). Pipeline stage: [Stage 8](../01-pipeline-architecture/stage-details/08-deployment-verification.md).

## 1. Choosing the strategy (risk classes)
| Change class | Examples | Strategy |
|---|---|---|
| Standard | stateless service code, config | **Canary** (standard profile, 5/8/12 min) |
| High-risk | auth, payment-core, DB *contract* phase, first release after >5-day freeze | **Canary** full profile (15/30/60 min + 24 h bake) + CAB |
| Instant-revert-critical | schema-coupled releases, mesh/config major upgrade | **Blue-green** (atomic flip, instant flip-back) |
| Hotfix | emergency fix | Canary standard profile; pipeline NOT bypassed |

## 2. Blue-green
### Topology
```
              Istio IngressGateway (mTLS, TLS1.3)
                         │
                VirtualService payments-api   ← atomic manifest update (100/0 ⇄ 0/100)
                 ┌───────┴────────┐
        novapay-prod-blue     novapay-prod-green
        (live, v1.4.2)        (idle → v1.5.0)
                 └───────┬────────┘
                novapay-shared: PostgreSQL 16 (+pgBouncer), Redis 7 cluster, RabbitMQ 3.13
```
### 5-step traffic-switching protocol
1. **Prepare** — deploy v(N) to idle colour via ArgoCD; wait Ready (startup/readiness probes).
2. **Verify** — smoke tests + synthetic payment against idle colour using header-based routing (`x-novapay-preview: green`), `verify_fleet_version.sh` (all pods = target digest).
3. **Warm** — pre-warm caches/connection pools (pgBouncer pools sized for both colours: pool_size ≤ DB max_connections ÷ 2.2).
4. **Switch** — single VirtualService patch moves 100% to green. Blue stops receiving new connections; **connection draining**: 30–60 s for HTTP (`preStop` 20 s + `terminationGracePeriodSeconds` 330 for settlement jobs up to 5 min).
5. **Observe & retain** — keep blue running warm for 30 min (instant flip-back = rollback); then scale to 0 and keep image/manifests for 24 h.

### Banking-specific controls
| Concern | Control |
|---|---|
| Shared DB | Only backward-compatible schema (expand-contract, [D4](../04-database-migration/database-migration.md)); both colours must pass the compatibility matrix |
| Sessions | Redis 7 cluster (3 masters) shared by both colours; session schema versioned; no sticky sessions |
| In-flight payments | RabbitMQ consumers on blue use graceful shutdown: stop consuming → finish in-flight → ack; **idempotency keys** make retried requests safe; settlement jobs hold a lease; switch waits for lease drain ≤5 min |
| Long-running transactions | Alert if any tx >30 s at switch time; defer switch up to 5 min, else abort |

## 3. Canary
### Phases (from brief A3.2; two timing profiles)
| Phase | Traffic | Standard | High-risk | Success criteria | Auto action |
|---|---|---|---|---|---|
| 1 Canary | 1–2% | 5 min | 15 min | error <0.1%, p99 <200 ms | proceed / auto-rollback |
| 2 Early adopter | 5–10% | 8 min | 30 min | error <0.05%, no critical alerts | proceed / auto-rollback |
| 3 Expansion | 25–50% | 12 min | 60 min | all SLOs met, no degradation vs baseline | proceed to 100% |
| 4 Full | 100% | verify 5 min | 24 h bake | full SLO compliance | mark stable |

A phase cannot promote until **minimum sample sizes** are reached (2k / 10k / 50k requests); otherwise it holds (extends) up to 2× duration, then aborts. UPI-scale traffic makes this satisfiable in minutes.

### Statistical analysis (implemented & tested)
- **Latency:** Welch's t-test (unequal variance), one-sided (H1: canary slower than baseline), α = 0.05 (95% confidence).
- **Error rate:** chi-squared 2×2 test on proportions (canary vs 7-day stable baseline), one-sided.
- **Practical significance guard:** statistical significance alone over-triggers with big samples (a 1 ms difference is "significant" at n=4000). A regression must be **both** p<0.05 **and** >5% mean-latency increase. *(Found when my first test failed — see test results.)*
- **Baseline:** rolling 7-day production stable-track baseline; excludes deploy windows and incidents.
- **Composite score** = 0.40·latency ratio + 0.40·error ratio + 0.20·resource ratio (1.0 = equal to baseline); rollback if >1.25.
- Absolute ceilings from the table always apply regardless of statistics.

### Test evidence
```
PASS healthy canary: got=PROMOTE expected=PROMOTE reasons=['all gates satisfied at 95% confidence']
PASS slow canary (latency regression): got=ROLLBACK expected=ROLLBACK reasons=['latency significantly worse (Welch p=0.0000, x1.44)']
PASS error spike: got=ROLLBACK expected=ROLLBACK reasons=['error rate 0.8000% > 0.1000%', 'errors significantly worse (chi2 p=0.0000)', 'composite score 11.23 >
PASS too little traffic: got=HOLD expected=HOLD reasons=['insufficient traffic: 300 < 2000']
PASS early-adopter stricter error ceiling: got=ROLLBACK expected=ROLLBACK reasons=['error rate 0.0750% > 0.0500%', 'errors significantly worse (chi2 p=0.0002)',
```

## 4. Automated rollback hooks
Category A/B/C triggers → [D6](../06-rollback-specification/rollback-specification.md). `rollback.sh` is independent of ArgoCD/CI and executes in seconds (VirtualService weights → stable). 

## 5. Fleet verification (Knight Capital lesson)
Implemented as [`verify_fleet_version.sh`](../../pipeline/scripts/verify_fleet_version.sh) — see [case-study-designs.md](../case-study-designs.md#1-knight-capital--fleet-verification-step).

## 6. Config/feature-flag progressive rollout
Flags default OFF in production; rollout 1% → 10% → 50% → 100% using the same analysis function, so config changes get the same rigor as code (Cloudflare lesson).
