# NovaPay Incident Response Playbook

> **Built by Aqib Ayoub Najar** · Track: DevOps & Cloud Engineer

## 1. Severity classification
| SEV | Definition | Response | Escalation | Updates |
|---|---|---|---|---|
| SEV-1 | Complete outage or data-integrity risk (e.g. UPI failing, double debits) | <5 min | CTO + CISO + VP Eng | every 30 min |
| SEV-2 | Major degradation affecting >10% users | <15 min | VP Eng + SRE Lead | hourly |
| SEV-3 | Minor degradation, workaround exists | <1 h | SRE on-call + Tech Lead | as needed |
| SEV-4 | Cosmetic, no user impact | next business day | assigned engineer | — |
Security/data incidents → CISO immediately regardless of SEV. RBI/NPCI reportable incidents → Head of Compliance.

## 2. 7-step response workflow
1. **Detect** (alert / customer report) — acknowledge page within SLA.
2. **Triage & classify** — assign SEV (30 s), name **Incident Commander (IC)**, Comms lead, Ops lead.
3. **Communicate** — internal Slack #incident-<id>; status page for SEV-1/2.
4. **Mitigate** — roll back first, diagnose later. Check recent deploys/flags/DB migrations/dependencies.
5. **Verify** — metrics back to baseline for 10 min; synthetic transactions OK; reconciliation of in-flight payments.
6. **Resolve & notify** — resolution message with impact summary; regulator notification if criteria met.
7. **Post-mortem** — blameless, within 3 business days; action items tracked with owners/dates; pipeline gap analysis.

## 3. Communication templates
**Initial (internal Slack)**
> 🔴 [SEV-1] <title> — detected <HH:MM IST>. Impact: <who/what>. IC: <name>. Current action: <rollback/investigating>. Next update: <HH:MM>.

**Status page (external, SEV-1/2)**
> We are investigating issues affecting <UPI payments / net banking>. Funds in transit are safe. Next update in 30 minutes.

**Update**
> Update <n>: <state>. Customer impact: <…>. Mitigation: <…>. ETA: <…>. Next update: <time>.

**Resolution**
> Resolved at <time>. Duration <x> min. Impact: <n> failed transactions, all reconciled/refunded by <time>. Root cause: <short>. Post-mortem due <date>.

**Regulator (RBI/NPCI) — Compliance only, if duration >30 min or data impact**
> Incident ID, start/end time, systems affected, customer impact, root cause (preliminary), mitigation, corrective actions, contact.

**Business/executive (SEV-1/2)**
> One paragraph: impact, revenue/customer exposure, status, ask (if any).

## 4. Post-mortem template
```
Title / ID / Date / SEV / Duration / IC
Summary (3 lines)  | Customer & business impact (numbers)
Timeline (IST, T+ offsets)  | Detection (how/when; MTTD)
Root cause & contributing factors (5 whys)
What went well / what went badly / where we got lucky
Pipeline gap: which gate/control should have caught this?
Action items: owner, due date, ticket, type (prevent/detect/mitigate)
Regulatory notifications made (who/when)
```
