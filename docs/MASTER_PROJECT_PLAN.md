# LifeOS master project plan

Planning snapshot: 17 December 2026 (IST) | Branch: `development/lifeos-foundation` | [Source commit](https://github.com/gauravprajapat-23/LifeOS/commit/c1c0148880dbfa04cd55a87febd7ea9bd7ebbd2e).

## Product and scope
LifeOS is a private Android-first, offline-first personal organizer for students, professionals and households. Build real persisted workflows, not sample dashboards. No required account, custom backend, paid API, cloud, or Firebase. Essential planner, habits, dashboard, reminders, water, basic goals and secure backup form the MVP; the full product includes diary/mood, finance, events, vault, sleep, life score, insights, widgets, recaps and all supporting modules. Future ideas in PRD §13 stay outside this baseline.

## Source control and current status
Read-only repository snapshot; original PRD, architecture, design, security, test and release documents are byte-preserved. Tracker includes verbatim source plus reconciliation. Current source evidence:
- P00: 8 VERIFIED, 3 IMPLEMENTED, 1 BLOCKED; scope and identity decisions still open.
- P01: 5 VERIFIED (limited source/host scope), 4 IMPLEMENTED, 1 BLOCKED. Native acceptance incomplete.
- P01B: 1 VERIFIED, 4 IMPLEMENTED, 3 BLOCKED. 32/32 Flutter tests and 39/39 Python tests passed, analyzer clean, formatter 25 files unchanged. Gradle help passed, full JDK installed.
- No debug APK, real Android migration, Keystore device test, merged manifest or production release verified. All 28 full QA gates remain PENDING.

| Measure | Count |
| --- | --- |
| Main task rows | 244 |
| Support modules | 11 |
| P01B supplemental tasks | 8 |
| QA gates | 28 |
| Total unique tracked IDs | 291 |
| BLOCKED | 5 |
| IMPLEMENTED | 11 |
| PENDING | 261 |
| VERIFIED | 14 |

Verified-row share = 14/291 (4.8%); not an effort-weighted completion percentage. Follow-up and QA rows overlap feature scope. No fixed completion date: PRD estimates 4–5 months or longer for full release, conditional on staffing, dependencies and verification.

## Phase roadmap
| Phase | Scope | Dependencies | Exit | Baseline status |
| --- | --- | --- | --- | --- |
| LOS-P00 | Product foundation | None | Approve scope and repository documentation | IN_PROGRESS |
| LOS-P01 | Flutter and database | P00 | Local build, migration and encryption foundation | IN_PROGRESS |
| LOS-P02 | Design system | P01 | Accessible reusable components | PENDING |
| LOS-P03 | Onboarding/navigation | P01, P02 | Offline first-success flow | PENDING |
| LOS-P04 | Planner/reminders | P01, P02, P03 | Persistent tasks and reliable scheduling | PENDING |
| LOS-P05 | Habits | P01, P02, P03 | Schedule-aware streaks | PENDING |
| LOS-P06 | Dashboard | P04, P05 | Reactive core dashboard; later cards gated by their modules | PENDING |
| LOS-P07 | Diary/mood | P01, P02, P03 | Private encrypted journal | PENDING |
| LOS-P08 | Finance | P01, P02, P03 | Exact financial arithmetic | PENDING |
| LOS-P09 | Goals/events | P04, P05, P08 | Linked progress and annual reminders | PENDING |
| LOS-P10 | Vault | P01, P02, P03 | Verified secure file lifecycle | PENDING |
| LOS-P11 | Water/sleep | P01, P02, P03 | Accurate local logs | PENDING |
| LOS-P12 | Life score | P06, P07, P08, P09, P11 | Explainable score with coverage | PENDING |
| LOS-P13 | Insights | P07, P08, P09, P11, P12 | Local explainable rules | PENDING |
| LOS-P14 | Widgets | P06, P09, P11, P12 | Native widget consistency | PENDING |
| LOS-P15 | Recap | P07, P08, P09, P11, P12, P13 | Real statistics and private sharing | PENDING |
| LOS-P16 | Backup/export | P07, P08, P09, P10, P11, P12, P13, P15 | Portable encrypted recovery | PENDING |
| LOS-P17 | Monetization | P03, P06 | Isolated ads and billing | PENDING |
| LOS-P18 | Accessibility/localization | P02, P03, P04, P05, P06, P07, P08, P09, P10, P11, P12, P13, P14, P15, P16, P17 | English/Hindi and accessible screens | PENDING |
| LOS-P19 | Security/performance | P16, P17, P18 | Security and benchmark evidence | PENDING |
| LOS-P20 | Regression | P19 | All QA gates passed | PENDING |
| LOS-P21 | Release preparation | P20 | Signed AAB and store checklist; publication separate | PENDING |

## Execution strategy and milestones
1. Foundation: clear B-04/B-05 and P00 approval gate, complete P01B; obtain verified debug APK and safe isolated Android acceptance before P02. B-02 branding clearance before release.
2. P02/P03: reusable accessible Material 3 components, English/Hindi-ready resources, offline onboarding and stable navigation.
3. P04/P05 in parallel once stable; P06 core dashboard depends on both. P07/P08/P10/P11 are independent only after security prerequisites; shared migration/crypto work serialized. P09 depends on planner, habits and finance. MVP recovery vertical slice described below.
4. P12–P16 integration after real upstream contracts; P17 isolated SDK/billing work can proceed once P03 and core P06 are accepted. P18 full UI/locale audit; P19 security and performance; P20 all regression; P21 signing/store prep.
5. Release is a separate owner decision; no CI, deploy, publish, force push or main changes under this package.

### MVP sequencing clarification (proposal, not status change)
P16 remains the full recovery phase. Before any user data is collected in an MVP test release, implement and verify an early recovery slice for exactly the MVP-owned datasets and their attachments, after the relevant security and schema gates. The full P16 row remains pending until ALL domains are supported. Basic goals may be staged after P04/P05, but P09 remains gated by P08 for savings goals. P06 core gate does not mark later finance, water/sleep, events, score or insights cards verified; later integrations must be finished when sources exist. Maintain a separate core-ready milestone to avoid circular gating. No dummy data or unsecured private feature rollout.

## Delivery governance
Product owner approves scope, brand, pricing, weights, final package ID, licenses and publication. Suggested roles (unassigned): engineering lead owns phase and dependency gates; Flutter lead owns UI/repositories; Android lead owns native adapters; data/security reviewer signs migrations, key lifecycle and backup; QA lead owns test evidence; release owner verifies policy and signing. Start only 2–3 nonconflicting tasks at once. One migration owner at a time. Use immutable source commit, documented task ID and small changes; review changes, execute local tests, record actual output and commit, then mark VERIFIED only for the tested scope. A blocker or failure prevents dependent acceptance; do not downgrade required work silently.

## Document map / source precedence
PRD controls scope; tracker controls status/IDs, architecture and security dictate technical contracts; refined documents specify proposed acceptance and scheduling. New planning documents do not assert new implementation. If there is conflict, preserve original requirement and log decision before changing scope.
| Document | Purpose |
| --- | --- |
| LifeOS_PRD.md | Original product specification |
| MASTER_PROJECT_PLAN.md | Roadmap and governance |
| DEVELOPMENT_TRACKER.md | Original IDs, status and evidence + reconciliation |
| PHASE_EXECUTION_PLAN.md | Per-task dependencies and execution gates |
| MILESTONE_TRACKER.md | Stage gates and approval |
| ARCHITECTURE.md | Original technical contracts |
| DATABASE_SCHEMA.md | Actual v1 table/column/constraint inventory |
| SCREEN_INVENTORY.md | Proposed 103 views, state and route IDs |
| DESIGN_SYSTEM.md | Original visual and reusable component spec |
| FEATURE_ACCEPTANCE.md | Per-feature testable outcomes |
| SECURITY_REQUIREMENTS.md | Original threat model and security rules |
| MONETIZATION_PLAN.md | Free/Pro boundaries and SDK safeguards |
| TEST_PLAN.md | Original test strategy |
| QA_TRACKER.md | 28 executable regression cases and host evidence |
| BUG_TRACKER.md | Known environment defects and intake |
| RISK_REGISTER.md | Risk owners and mitigation |
| BLOCKER_TRACKER.md | Current/historical blockers and decision gates |
| PERFORMANCE_TRACKER.md | Benchmark budgets and procedure |
| RELEASE_CHECKLIST.md | Original release gates |
| CHANGELOG.md | Evidence-based history and documentation snapshot |

Source PRD: [LifeOS_PRD.md](https://github.com/gauravprajapat-23/LifeOS/blob/c1c0148880dbfa04cd55a87febd7ea9bd7ebbd2e/LifeOS_PRD.md); [original tracker](https://github.com/gauravprajapat-23/LifeOS/blob/c1c0148880dbfa04cd55a87febd7ea9bd7ebbd2e/DEVELOPMENT_TRACKER.md); [architecture](https://github.com/gauravprajapat-23/LifeOS/blob/c1c0148880dbfa04cd55a87febd7ea9bd7ebbd2e/ARCHITECTURE.md); [P01B verification](https://github.com/gauravprajapat-23/LifeOS/blob/c1c0148880dbfa04cd55a87febd7ea9bd7ebbd2e/docs/P01B_ANDROID_ACCEPTANCE.md).
