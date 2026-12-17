# LifeOS risk register

Planning snapshot: 17 December 2026 (IST) | Branch: `development/lifeos-foundation` | [Source commit](https://github.com/gauravprajapat-23/LifeOS/commit/c1c0148880dbfa04cd55a87febd7ea9bd7ebbd2e).

Proposed qualitative ratings (High/Medium/Low), not measured probabilities; owner roles unassigned. Review at each milestone and when dependency or security scope changes. Record residual risk approval before release. Open risks do not mean those defects have occurred.
| ID | Risk / cause | Likelihood | Impact | Mitigation and trigger | Owner role | Status |
| --- | --- | --- | --- | --- | --- | --- |
| R-01 | SDK license/platform 35 and CMake not installed | High | High | B-04: owner review then sanctioned install; build evidence required | Android lead | OPEN |
| R-02 | No emulator/physical coverage | High | High | B-05: disposable emulator plus defined physical matrix; native tests before P02 | QA lead | OPEN |
| R-03 | Brand and provisional ID conflict | Medium | High | B-02: name clearance; avoid permanent registration until owner choice | Product owner | OPEN |
| R-04 | Loss/invalidation of device-bound keys | Medium | Critical | Fail closed; independent initialization gate; explicit recovery UX and portable restore tests | Security | OPEN |
| R-05 | Interrupted DB migration or restore loses data | Medium | Critical | Immutable snapshots, transaction/staging and atomic generation pointer; corruption/kill tests | Data/security | OPEN |
| R-06 | Sensitive structural metadata or logs leak | Medium | High | Classify data, minimize indexes, redacted codes, storage/SDK audit | Security | OPEN |
| R-07 | Ad/billing SDK accesses private context | Medium | High | Isolated adapters, positive placement allowlist, consent and network inspection | Security/billing | OPEN |
| R-08 | No-backend entitlement fraud or stale revocation | High | Medium | Online reconciliation when allowed; no local flag grant; disclose limitations; D-02 | Billing/product | OPEN |
| R-09 | Large datasets slow queries/startup/memory | Medium | High | Pagination, indexes, isolates, synthetic stress and physical-device benchmarks | Engineering | OPEN |
| R-10 | Recurrence/clock/DST duplication | Medium | High | Stable occurrence keys, revisions and deterministic injected-clock tests | Planner/QA | OPEN |
| R-11 | Currency rounding/transfer errors | Medium | High | Minor units, explicit currency, atomic transfers and fixture reconciliation | Finance/QA | OPEN |
| R-12 | Cross-phase dependency cycle | High | Medium | D-04; core-ready P06 vs later card gates; one migration owner | Engineering | OPEN |
| R-13 | Native permission changes break workflow | Medium | High | Least privilege, optional denial fallback, merged manifest/device tests | Android/QA | OPEN |
| R-14 | Scope creep and schedule optimism | High | Medium | MVP boundary, WIP cap, evidence-based estimation and change requests | Product owner | OPEN |
| R-15 | Play policy/SDK changes | Medium | High | Review official rules close to P21, update checklist on actual SDK configuration | Release | OPEN |
| R-16 | Localization/layout and accessible states missed | Medium | Medium | ARB keys, TalkBack, scaling, all routes and themes P18 | Design/QA | OPEN |
| R-17 | Backup size/KDF resource exhaustion | Medium | High | Bound KDF, manifest, chunks and space; test malformed inputs/low storage | Security/QA | OPEN |
| R-18 | Wellness/score data misinterpreted as diagnosis or worth | Medium | Medium | Descriptive insights, user goals, visible coverage, no causal/medical claims | Product/QA | OPEN |
| R-19 | Signing key exposure or unapproved publishing | Low | Critical | Owner-controlled signing outside repo; authorization gate and no CI | Release | OPEN |

## Risk review fields
| Risk ID | Review date | New evidence | Remaining likelihood / impact | Action owner | Target gate | Accepted by |
|---|---|---|---|---|---|---|
| — | — | — | — | TBD | — | — |
