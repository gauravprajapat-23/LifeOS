# LifeOS — Development Tracker

Version: 1.2 | Baseline: LifeOS_PRD.md v1.0 | Repository: https://github.com/gauravprajapat-23/LifeOS

PRD SHA-256: `e7b8ebf6f97af4aa5f8ecf41fea128a6a2eef81683416e3982c67ca2c1ddbce2`

LOS-P00 and LOS-P01 remain IN_PROGRESS. The generated Android project, resolved dependency lockfile and generated Drift source are present; B-03 is resolved. At the audited main commit `37dc16a`, 39 Python host checks passed. The owner’s Windows debug APK at `3fcc927` built and installed; the owner opened it and reached setup/settings. Full Android integration, database reopen, Keystore, and merged-manifest acceptance remain pending. P02 remains gated on P01B-08. No CI, deployment or publication authorized.

## Workflow

Status: PENDING → IN_PROGRESS → IMPLEMENTED → VERIFIED. FAILED denotes an executed acceptance check that did not pass; BLOCKED requires a blocker ID; DEFERRED requires explicit approval. Only VERIFIED counts as complete. Record owner, commit, commands, results and device evidence in the evidence log. Never mark a feature complete based on code alone. Run 2–3 independent tasks in parallel only after dependencies and shared contracts are stable.

## Phase register

| Phase | Scope | Dependencies | Exit gate | Status |
|---|---|---|---|---|
| LOS-P00 | Product foundation | None | Approve scope and repository documentation | IN_PROGRESS |
| LOS-P01 | Flutter and database | P00 | Local build, migration and encryption foundation | IN_PROGRESS |
| LOS-P02 | Design system | P01 | Accessible reusable components | IN_PROGRESS |
| LOS-P03 | Onboarding/navigation | P01, P02 | Offline first-success flow | IN_PROGRESS |
| LOS-P04 | Planner/reminders | P01, P02, P03 | Persistent tasks and reliable scheduling | IN_PROGRESS |
| LOS-P05 | Habits | P01, P02, P03 | Schedule-aware streaks | IN_PROGRESS |
| LOS-P06 | Dashboard | P04, P05 | Reactive core dashboard; later cards gated by their modules | IN_PROGRESS |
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

## Detailed task register

Priority: P0 foundation/security/release or QA critical gate; P1 required product or supporting capability; P2 explicitly optional platform integration. For each untouched PENDING row, changed files, command, actual result, commit and blocker are none/not run; remaining work is its work and acceptance criterion. Updated tasks have individual evidence in the progress register below.

Every row additionally requires applicable validation, persistence, offline operation, UI states, unit/widget/integration tests and evidence. Feature rows inherit their module acceptance gate. Cross-phase integrations may be staged, but the feature remains pending until all required data sources are verified.

### LOS-P00 — Product foundation

| Task ID | Work | Dependencies | Acceptance criterion | Status | Priority |
|---|---|---|---|---|---|
| P00-01 | Approve PRD and resolve scope ambiguities | None | Approve PRD and resolve scope ambiguities completed with reviewable evidence; applicable phase gate: Approve scope and repository documentation | IMPLEMENTED | P0 |
| P00-02 | Check name and trademark | None | Check name and trademark completed with reviewable evidence; applicable phase gate: Approve scope and repository documentation | BLOCKED | P0 |
| P00-03 | Inspect repository and workflows before writes | None | Inspect repository and workflows before writes completed with reviewable evidence; applicable phase gate: Approve scope and repository documentation | VERIFIED | P0 |
| P00-04 | Commit PRD and tracker | None | Commit PRD and tracker completed with reviewable evidence; applicable phase gate: Approve scope and repository documentation | VERIFIED | P0 |
| P00-05 | Create architecture document | None | Create architecture document completed with reviewable evidence; applicable phase gate: Approve scope and repository documentation | VERIFIED | P0 |
| P00-06 | Create security requirements | None | Create security requirements completed with reviewable evidence; applicable phase gate: Approve scope and repository documentation | VERIFIED | P0 |
| P00-07 | Create design system document | None | Create design system document completed with reviewable evidence; applicable phase gate: Approve scope and repository documentation | VERIFIED | P0 |
| P00-08 | Create test plan | None | Create test plan completed with reviewable evidence; applicable phase gate: Approve scope and repository documentation | VERIFIED | P0 |
| P00-09 | Create release checklist and README | None | Create release checklist and README completed with reviewable evidence; applicable phase gate: Approve scope and repository documentation | VERIFIED | P0 |
| P00-10 | Define module contracts and dependency graph | None | Define module contracts and dependency graph completed with reviewable evidence; applicable phase gate: Approve scope and repository documentation | VERIFIED | P0 |
| P00-11 | Verify Flutter Android SDK and JDK | None | Verify Flutter Android SDK and JDK completed with reviewable evidence; applicable phase gate: Approve scope and repository documentation | IMPLEMENTED | P0 |
| P00-12 | Approve architecture and branch strategy | None | Approve architecture and branch strategy completed with reviewable evidence; applicable phase gate: Approve scope and repository documentation | IMPLEMENTED | P0 |

### LOS-P01 — Flutter and database

| Task ID | Work | Dependencies | Acceptance criterion | Status | Priority |
|---|---|---|---|---|---|
| P01-01 | Initialize Flutter project and package ID | P00 | Initialize Flutter project and package ID completed with reviewable evidence; applicable phase gate: Local build, migration and encryption foundation | VERIFIED | P0 |
| P01-02 | Pin compatible dependencies and lockfile | P00 | Pin compatible dependencies and lockfile completed with reviewable evidence; applicable phase gate: Local build, migration and encryption foundation | VERIFIED | P0 |
| P01-03 | Set up Riverpod and GoRouter | P00 | Set up Riverpod and GoRouter completed with reviewable evidence; applicable phase gate: Local build, migration and encryption foundation | IMPLEMENTED | P0 |
| P01-04 | Define domain repository interfaces | P00 | Define domain repository interfaces completed with reviewable evidence; applicable phase gate: Local build, migration and encryption foundation | VERIFIED | P0 |
| P01-05 | Create SQLite schema with foreign keys and indexes | P00 | Create SQLite schema with foreign keys and indexes completed with reviewable evidence; applicable phase gate: Local build, migration and encryption foundation | VERIFIED | P0 |
| P01-06 | Implement migration runner and transaction tests | P00 | Implement migration runner and transaction tests completed with reviewable evidence; applicable phase gate: Local build, migration and encryption foundation | IMPLEMENTED | P0 |
| P01-07 | Implement Keystore key lifecycle and authenticated encryption | P00 | Implement Keystore key lifecycle and authenticated encryption completed with reviewable evidence; applicable phase gate: Local build, migration and encryption foundation | IMPLEMENTED | P0 |
| P01-08 | Define encrypted backup format and restore staging contract | P00 | Define encrypted backup format and restore staging contract completed with reviewable evidence; applicable phase gate: Local build, migration and encryption foundation | VERIFIED | P0 |
| P01-09 | Configure permission and logging policies | P00 | Configure permission and logging policies completed with reviewable evidence; applicable phase gate: Local build, migration and encryption foundation | IMPLEMENTED | P0 |
| P01-10 | Run local analyze test and debug build | P00 | Run local analyze test and debug build completed with reviewable evidence; applicable phase gate: Local build, migration and encryption foundation | BLOCKED | P0 |

### LOS-P02 — Design system

| Task ID | Work | Dependencies | Acceptance criterion | Status | Priority |
|---|---|---|---|---|---|
| P02-01 | Define Material 3 tokens and themes | P01 | Define Material 3 tokens and themes completed with reviewable evidence; applicable phase gate: Accessible reusable components | IMPLEMENTED | P1 |
| P02-02 | Build reusable buttons inputs cards dialogs and navigation | P01 | Build reusable buttons inputs cards dialogs and navigation completed with reviewable evidence; applicable phase gate: Accessible reusable components | IN_PROGRESS | P1 |
| P02-03 | Implement empty loading error denied and recovery components | P01 | Implement empty loading error denied and recovery components completed with reviewable evidence; applicable phase gate: Accessible reusable components | IN_PROGRESS | P1 |
| P02-04 | Test contrast text scaling and adaptive layouts | P01 | Test contrast text scaling and adaptive layouts completed with reviewable evidence; applicable phase gate: Accessible reusable components | PENDING | P1 |

### LOS-P03 — Onboarding/navigation

| Task ID | Work | Dependencies | Acceptance criterion | Status | Priority |
|---|---|---|---|---|---|
| P03-01 | Skippable onboarding and module selection | P01, P02 | Skippable onboarding and module selection completed with reviewable evidence; applicable phase gate: Offline first-success flow | IMPLEMENTED | P1 |
| P03-02 | Persist preferences and first activity | P01, P02 | Persist preferences and first activity completed with reviewable evidence; applicable phase gate: Offline first-success flow | IN_PROGRESS | P1 |
| P03-03 | Implement navigation and back behavior | P01, P02 | Implement navigation and back behavior completed with reviewable evidence; applicable phase gate: Offline first-success flow | IN_PROGRESS | P1 |
| P03-04 | Implement settings and permission education | P01, P02 | Implement settings and permission education completed with reviewable evidence; applicable phase gate: Offline first-success flow | IMPLEMENTED | P1 |

### LOS-P04 — Planner/reminders

| Task ID | Work | Dependencies | Acceptance criterion | Status | Priority |
|---|---|---|---|---|---|
| P04-01 | Implement notification scheduler with stable IDs | P01, P02, P03 | Implement notification scheduler with stable IDs completed with reviewable evidence; applicable phase gate: Persistent tasks and reliable scheduling | IN_PROGRESS | P1 |
| P04-02 | Reconcile reboot timezone and permission changes | P01, P02, P03 | Reconcile reboot timezone and permission changes completed with reviewable evidence; applicable phase gate: Persistent tasks and reliable scheduling | IN_PROGRESS | P1 |
| P04-03 | Test quiet hours and notification cancellation | P01, P02, P03 | Test quiet hours and notification cancellation completed with reviewable evidence; applicable phase gate: Persistent tasks and reliable scheduling | PENDING | P1 |
| LOS-F02-01 | Task CRUD and duplicate. | P01, P02, P03 | Demonstrate Task CRUD and duplicate with real records or platform behavior; verify module gate below | IN_PROGRESS | P1 |
| LOS-F02-02 | day/week/month calendar. | P01, P02, P03 | Demonstrate day/week/month calendar with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F02-03 | priorities. | P01, P02, P03 | Demonstrate priorities with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F02-04 | subtasks. | P01, P02, P03 | Demonstrate subtasks with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F02-05 | recurrence. | P01, P02, P03 | Demonstrate recurrence with real records or platform behavior; verify module gate below | IN_PROGRESS | P1 |
| LOS-F02-06 | categories/tags/colors. | P01, P02, P03 | Demonstrate categories/tags/colors with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F02-07 | due dates. | P01, P02, P03 | Demonstrate due dates with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F02-08 | local notifications. | P01, P02, P03 | Demonstrate local notifications with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F02-09 | overdue management. | P01, P02, P03 | Demonstrate overdue management with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F02-10 | snooze/reschedule. | P01, P02, P03 | Demonstrate snooze/reschedule with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F02-11 | notes/attachments. | P01, P02, P03 | Demonstrate notes/attachments with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F02-12 | search/filter/sort. | P01, P02, P03 | Demonstrate search/filter/sort with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F02-13 | completion history. | P01, P02, P03 | Demonstrate completion history with real records or platform behavior; verify module gate below | IN_PROGRESS | P1 |
| LOS-F02-14 | reports. | P01, P02, P03 | Demonstrate reports with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F02-15 | drag scheduling. | P01, P02, P03 | Demonstrate drag scheduling with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F02-16 | optional device calendar. | P01, P02, P03 | Demonstrate optional device calendar with real records or platform behavior; verify module gate below | PENDING | P2 |

**LOS-F02 module gate:** Recurrence is idempotent; reboot, timezone changes and denied notification permission are handled.


### LOS-P05 — Habits

| Task ID | Work | Dependencies | Acceptance criterion | Status | Priority |
|---|---|---|---|---|---|
| LOS-F03-01 | Custom habits. | P01, P02, P03 | Demonstrate Custom habits with real records or platform behavior; verify module gate below | IN_PROGRESS | P1 |
| LOS-F03-02 | templates. | P01, P02, P03 | Demonstrate templates with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F03-03 | custom frequency. | P01, P02, P03 | Demonstrate custom frequency with real records or platform behavior; verify module gate below | IN_PROGRESS | P1 |
| LOS-F03-04 | positive/reduction habits. | P01, P02, P03 | Demonstrate positive/reduction habits with real records or platform behavior; verify module gate below | IN_PROGRESS | P1 |
| LOS-F03-05 | numeric and binary tracking. | P01, P02, P03 | Demonstrate numeric and binary tracking with real records or platform behavior; verify module gate below | IN_PROGRESS | P1 |
| LOS-F03-06 | current/longest streak. | P01, P02, P03 | Demonstrate current/longest streak with real records or platform behavior; verify module gate below | IN_PROGRESS | P1 |
| LOS-F03-07 | heatmap. | P01, P02, P03 | Demonstrate heatmap with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F03-08 | completion rate. | P01, P02, P03 | Demonstrate completion rate with real records or platform behavior; verify module gate below | IN_PROGRESS | P1 |
| LOS-F03-09 | reminders. | P01, P02, P03 | Demonstrate reminders with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F03-10 | badges. | P01, P02, P03 | Demonstrate badges with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F03-11 | pause/archive. | P01, P02, P03 | Demonstrate pause/archive with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F03-12 | rest days. | P01, P02, P03 | Demonstrate rest days with real records or platform behavior; verify module gate below | IN_PROGRESS | P1 |
| LOS-F03-13 | monthly reports. | P01, P02, P03 | Demonstrate monthly reports with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F03-14 | recovery suggestions. | P01, P02, P03 | Demonstrate recovery suggestions with real records or platform behavior; verify module gate below | PENDING | P1 |

**LOS-F03 module gate:** Streaks respect schedules and rest days; edits preserve historical schedule semantics.


### LOS-P06 — Dashboard

| Task ID | Work | Dependencies | Acceptance criterion | Status | Priority |
|---|---|---|---|---|---|
| P06-01 | Integrate planner and habit cards | P04, P05 | Integrate planner and habit cards completed with reviewable evidence; applicable phase gate: Reactive core dashboard; later cards gated by their modules | PENDING | P1 |
| P06-02 | Gate unavailable modules without fake data | P04, P05 | Gate unavailable modules without fake data completed with reviewable evidence; applicable phase gate: Reactive core dashboard; later cards gated by their modules | PENDING | P1 |
| P06-03 | Integrate remaining cards as their dependencies complete | P04, P05 | Integrate remaining cards as their dependencies complete completed with reviewable evidence; applicable phase gate: Reactive core dashboard; later cards gated by their modules | PENDING | P1 |
| LOS-F01-01 | Greeting/date. | P04, P05 | Demonstrate Greeting/date with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F01-02 | task summary. | P04, P05 | Demonstrate task summary with real records or platform behavior; verify module gate below | IN_PROGRESS | P1 |
| LOS-F01-03 | habit summary. | P04, P05 | Demonstrate habit summary with real records or platform behavior; verify module gate below | IN_PROGRESS | P1 |
| LOS-F01-04 | life score. | P04, P05; integration P12 | Demonstrate life score with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F01-05 | water/sleep summary. | P04, P05; integration P11 | Demonstrate water/sleep summary with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F01-06 | expense/budget summary. | P04, P05; integration P08 | Demonstrate expense/budget summary with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F01-07 | upcoming events. | P04, P05; integration P09 | Demonstrate upcoming events with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F01-08 | reorder/hide cards. | P04, P05 | Demonstrate reorder/hide cards with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F01-09 | quick add. | P04, P05 | Demonstrate quick add with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F01-10 | morning/evening check-in. | P04, P05 | Demonstrate morning/evening check-in with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F01-11 | offline insights. | P04, P05; integration P13 | Demonstrate offline insights with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F01-12 | reactive refresh. | P04, P05 | Demonstrate reactive refresh with real records or platform behavior; verify module gate below | PENDING | P1 |

**LOS-F01 module gate:** All cards derive from real records and refresh after writes, including offline.


### LOS-P07 — Diary/mood

| Task ID | Work | Dependencies | Acceptance criterion | Status | Priority |
|---|---|---|---|---|---|
| LOS-F04-01 | Local entries. | P01, P02, P03 | Demonstrate Local entries with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F04-02 | rich text. | P01, P02, P03 | Demonstrate rich text with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F04-03 | photos. | P01, P02, P03 | Demonstrate photos with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F04-04 | voice recording. | P01, P02, P03 | Demonstrate voice recording with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F04-05 | mood selection. | P01, P02, P03 | Demonstrate mood selection with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F04-06 | emotion/activity tags. | P01, P02, P03 | Demonstrate emotion/activity tags with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F04-07 | prompts. | P01, P02, P03 | Demonstrate prompts with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F04-08 | gratitude. | P01, P02, P03 | Demonstrate gratitude with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F04-09 | search/calendar. | P01, P02, P03 | Demonstrate search/calendar with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F04-10 | private lock. | P01, P02, P03 | Demonstrate private lock with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F04-11 | trends. | P01, P02, P03 | Demonstrate trends with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F04-12 | on-this-day. | P01, P02, P03 | Demonstrate on-this-day with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F04-13 | PDF/text export. | P01, P02, P03 | Demonstrate PDF/text export with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F04-14 | reminders. | P01, P02, P03 | Demonstrate reminders with real records or platform behavior; verify module gate below | PENDING | P1 |

**LOS-F04 module gate:** Private content never enters ads or logs; mood summaries are descriptive, not diagnostic.


### LOS-P08 — Finance

| Task ID | Work | Dependencies | Acceptance criterion | Status | Priority |
|---|---|---|---|---|---|
| LOS-F05-01 | Income/expense. | P01, P02, P03 | Demonstrate Income/expense with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F05-02 | categories. | P01, P02, P03 | Demonstrate categories with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F05-03 | cash/bank/wallet accounts. | P01, P02, P03 | Demonstrate cash/bank/wallet accounts with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F05-04 | budgets. | P01, P02, P03 | Demonstrate budgets with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F05-05 | recurring expenses. | P01, P02, P03 | Demonstrate recurring expenses with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F05-06 | subscription tracking. | P01, P02, P03 | Demonstrate subscription tracking with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F05-07 | bills. | P01, P02, P03 | Demonstrate bills with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F05-08 | savings. | P01, P02, P03 | Demonstrate savings with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F05-09 | transfers. | P01, P02, P03 | Demonstrate transfers with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F05-10 | receipts. | P01, P02, P03 | Demonstrate receipts with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F05-11 | charts. | P01, P02, P03 | Demonstrate charts with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F05-12 | CSV/PDF. | P01, P02, P03 | Demonstrate CSV/PDF with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F05-13 | currencies. | P01, P02, P03 | Demonstrate currencies with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F05-14 | budget alerts. | P01, P02, P03 | Demonstrate budget alerts with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F05-15 | comparisons. | P01, P02, P03 | Demonstrate comparisons with real records or platform behavior; verify module gate below | PENDING | P1 |

**LOS-F05 module gate:** Use integer minor units; transfers are excluded from income/expense; currencies remain separate without explicit rates.


### LOS-P09 — Goals/events

| Task ID | Work | Dependencies | Acceptance criterion | Status | Priority |
|---|---|---|---|---|---|
| LOS-F06-01 | Short/long-term goals. | P04, P05, P08 | Demonstrate Short/long-term goals with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F06-02 | categories. | P04, P05, P08 | Demonstrate categories with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F06-03 | deadlines. | P04, P05, P08 | Demonstrate deadlines with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F06-04 | milestones. | P04, P05, P08 | Demonstrate milestones with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F06-05 | numeric progress. | P04, P05, P08 | Demonstrate numeric progress with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F06-06 | linked tasks/habits. | P04, P05, P08 | Demonstrate linked tasks/habits with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F06-07 | savings goals. | P04, P05, P08 | Demonstrate savings goals with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F06-08 | vision board. | P04, P05, P08 | Demonstrate vision board with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F06-09 | reminders. | P04, P05, P08 | Demonstrate reminders with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F06-10 | celebrations. | P04, P05, P08 | Demonstrate celebrations with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F06-11 | reflection. | P04, P05, P08 | Demonstrate reflection with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F06-12 | archive. | P04, P05, P08 | Demonstrate archive with real records or platform behavior; verify module gate below | PENDING | P1 |

**LOS-F06 module gate:** Progress is derived from real logs; linked actions cannot be double-counted.

| Task ID | Work | Dependencies | Acceptance criterion | Status | Priority |
|---|---|---|---|---|---|---|
| LOS-F07-01 | Birthdays. | P04, P05, P08 | Demonstrate Birthdays with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F07-02 | anniversaries. | P04, P05, P08 | Demonstrate anniversaries with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F07-03 | custom events. | P04, P05, P08 | Demonstrate custom events with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F07-04 | annual recurrence. | P04, P05, P08 | Demonstrate annual recurrence with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F07-05 | optional contact import. | P04, P05, P08 | Demonstrate optional contact import with real records or platform behavior; verify module gate below | PENDING | P2 |
| LOS-F07-06 | countdowns. | P04, P05, P08 | Demonstrate countdowns with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F07-07 | advance reminders. | P04, P05, P08 | Demonstrate advance reminders with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F07-08 | gifts. | P04, P05, P08 | Demonstrate gifts with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F07-09 | notes. | P04, P05, P08 | Demonstrate notes with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F07-10 | dashboard. | P04, P05, P08 | Demonstrate dashboard with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F07-11 | greeting templates. | P04, P05, P08 | Demonstrate greeting templates with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F07-12 | share sheet. | P04, P05, P08 | Demonstrate share sheet with real records or platform behavior; verify module gate below | PENDING | P1 |

**LOS-F07 module gate:** February 29 recurrence supports February 28 or March 1; reminders remain correct after reboot.


### LOS-P10 — Vault

| Task ID | Work | Dependencies | Acceptance criterion | Status | Priority |
|---|---|---|---|---|---|
| P10-01 | Threat model and file format review | P01, P02, P03 | Threat model and file format review completed with reviewable evidence; applicable phase gate: Verified secure file lifecycle | PENDING | P1 |
| P10-02 | Verify key invalidation and recovery behavior | P01, P02, P03 | Verify key invalidation and recovery behavior completed with reviewable evidence; applicable phase gate: Verified secure file lifecycle | PENDING | P1 |
| P10-03 | Test temporary sharing cleanup and recents protection | P01, P02, P03 | Test temporary sharing cleanup and recents protection completed with reviewable evidence; applicable phase gate: Verified secure file lifecycle | PENDING | P1 |
| LOS-F08-01 | PDF/image import. | P01, P02, P03 | Demonstrate PDF/image import with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F08-02 | categories. | P01, P02, P03 | Demonstrate categories with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F08-03 | encryption. | P01, P02, P03 | Demonstrate encryption with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F08-04 | PIN/biometrics. | P01, P02, P03 | Demonstrate PIN/biometrics with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F08-05 | auto-lock. | P01, P02, P03 | Demonstrate auto-lock with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F08-06 | expiry alerts. | P01, P02, P03 | Demonstrate expiry alerts with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F08-07 | camera capture. | P01, P02, P03 | Demonstrate camera capture with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F08-08 | secure preview. | P01, P02, P03 | Demonstrate secure preview with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F08-09 | metadata search. | P01, P02, P03 | Demonstrate metadata search with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F08-10 | encrypted backup. | P01, P02, P03; integration P16 | Demonstrate encrypted backup with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F08-11 | explicit sharing. | P01, P02, P03 | Demonstrate explicit sharing with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F08-12 | screenshot protection. | P01, P02, P03 | Demonstrate screenshot protection with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F08-13 | offline scan/crop. | P01, P02, P03 | Demonstrate offline scan/crop with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F08-14 | deletion. | P01, P02, P03 | Demonstrate deletion with real records or platform behavior; verify module gate below | PENDING | P1 |

**LOS-F08 module gate:** Authenticated encryption, Keystore-protected keys, no ads, no plaintext previews in recents; temporary shared files expire.


### LOS-P11 — Water/sleep

| Task ID | Work | Dependencies | Acceptance criterion | Status | Priority |
|---|---|---|---|---|---|
| LOS-F09-01 | Custom goal. | P01, P02, P03 | Demonstrate Custom goal with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F09-02 | quick amounts. | P01, P02, P03 | Demonstrate quick amounts with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F09-03 | bottle sizes. | P01, P02, P03 | Demonstrate bottle sizes with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F09-04 | ml/litre. | P01, P02, P03 | Demonstrate ml/litre with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F09-05 | reminders. | P01, P02, P03 | Demonstrate reminders with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F09-06 | history. | P01, P02, P03 | Demonstrate history with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F09-07 | trends. | P01, P02, P03 | Demonstrate trends with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F09-08 | edit/undo. | P01, P02, P03 | Demonstrate edit/undo with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F09-09 | widget. | P01, P02, P03; integration P14 | Demonstrate widget with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F09-10 | quiet hours. | P01, P02, P03 | Demonstrate quiet hours with real records or platform behavior; verify module gate below | PENDING | P1 |

**LOS-F09 module gate:** Totals equal logged quantities; goals are user-defined, not medical recommendations.

| Task ID | Work | Dependencies | Acceptance criterion | Status | Priority |
|---|---|---|---|---|---|---|
| LOS-F10-01 | Manual bedtime/wake time. | P01, P02, P03 | Demonstrate Manual bedtime/wake time with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F10-02 | duration. | P01, P02, P03 | Demonstrate duration with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F10-03 | subjective quality. | P01, P02, P03 | Demonstrate subjective quality with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F10-04 | goals. | P01, P02, P03 | Demonstrate goals with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F10-05 | reminders. | P01, P02, P03 | Demonstrate reminders with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F10-06 | history. | P01, P02, P03 | Demonstrate history with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F10-07 | trends. | P01, P02, P03 | Demonstrate trends with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F10-08 | naps. | P01, P02, P03 | Demonstrate naps with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F10-09 | notes. | P01, P02, P03 | Demonstrate notes with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F10-10 | optional Health Connect. | P01, P02, P03 | Demonstrate optional Health Connect with real records or platform behavior; verify module gate below | PENDING | P2 |
| LOS-F10-11 | consistency. | P01, P02, P03 | Demonstrate consistency with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F10-12 | widget. | P01, P02, P03; integration P14 | Demonstrate widget with real records or platform behavior; verify module gate below | PENDING | P1 |

**LOS-F10 module gate:** Handle midnight, timezone and DST; no unsupported sleep-stage or medical claims.


### LOS-P12 — Life score

| Task ID | Work | Dependencies | Acceptance criterion | Status | Priority |
|---|---|---|---|---|---|
| LOS-F11-01 | Weighted calculation. | P06, P07, P08, P09, P11 | Demonstrate Weighted calculation with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F11-02 | reactive updates. | P06, P07, P08, P09, P11 | Demonstrate reactive updates with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F11-03 | history. | P06, P07, P08, P09, P11 | Demonstrate history with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F11-04 | averages. | P06, P07, P08, P09, P11 | Demonstrate averages with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F11-05 | breakdown. | P06, P07, P08, P09, P11 | Demonstrate breakdown with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F11-06 | preferences. | P06, P07, P08, P09, P11 | Demonstrate preferences with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F11-07 | disabled-module exclusion. | P06, P07, P08, P09, P11 | Demonstrate disabled-module exclusion with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F11-08 | snapshots. | P06, P07, P08, P09, P11 | Demonstrate snapshots with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F11-09 | suggestions. | P06, P07, P08, P09, P11 | Demonstrate suggestions with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F11-10 | progress cards. | P06, P07, P08, P09, P11 | Demonstrate progress cards with real records or platform behavior; verify module gate below | PENDING | P1 |

**LOS-F11 module gate:** Normalize enabled applicable weights; distinguish missing data from incomplete activity; version historical scores.


### LOS-P13 — Insights

| Task ID | Work | Dependencies | Acceptance criterion | Status | Priority |
|---|---|---|---|---|---|
| LOS-F14-01 | Local rules. | P07, P08, P09, P11, P12 | Demonstrate Local rules with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F14-02 | period comparisons. | P07, P08, P09, P11, P12 | Demonstrate period comparisons with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F14-03 | habits. | P07, P08, P09, P11, P12 | Demonstrate habits with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F14-04 | spending. | P07, P08, P09, P11, P12 | Demonstrate spending with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F14-05 | sleep. | P07, P08, P09, P11, P12 | Demonstrate sleep with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F14-06 | goals. | P07, P08, P09, P11, P12 | Demonstrate goals with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F14-07 | mood. | P07, P08, P09, P11, P12 | Demonstrate mood with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F14-08 | cross-module patterns. | P07, P08, P09, P11, P12 | Demonstrate cross-module patterns with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F14-09 | suggestions. | P07, P08, P09, P11, P12 | Demonstrate suggestions with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F14-10 | explanations. | P07, P08, P09, P11, P12 | Demonstrate explanations with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F14-11 | minimum samples. | P07, P08, P09, P11, P12 | Demonstrate minimum samples with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F14-12 | dismiss/preferences. | P07, P08, P09, P11, P12 | Demonstrate dismiss/preferences with real records or platform behavior; verify module gate below | PENDING | P1 |

**LOS-F14 module gate:** Show date range and calculation; suppress insufficient data and unsupported causal claims.


### LOS-P14 — Widgets

| Task ID | Work | Dependencies | Acceptance criterion | Status | Priority |
|---|---|---|---|---|---|
| LOS-F12-01 | Score. | P06, P09, P11, P12 | Demonstrate Score with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F12-02 | tasks. | P06, P09, P11, P12 | Demonstrate tasks with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F12-03 | habits. | P06, P09, P11, P12 | Demonstrate habits with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F12-04 | water quick add. | P06, P09, P11, P12 | Demonstrate water quick add with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F12-05 | expenses. | P06, P09, P11, P12 | Demonstrate expenses with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F12-06 | events. | P06, P09, P11, P12 | Demonstrate events with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F12-07 | goals. | P06, P09, P11, P12 | Demonstrate goals with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F12-08 | shortcuts. | P06, P09, P11, P12 | Demonstrate shortcuts with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F12-09 | themes. | P06, P09, P11, P12 | Demonstrate themes with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F12-10 | sizes. | P06, P09, P11, P12 | Demonstrate sizes with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F12-11 | refresh. | P06, P09, P11, P12 | Demonstrate refresh with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F12-12 | privacy mode. | P06, P09, P11, P12 | Demonstrate privacy mode with real records or platform behavior; verify module gate below | PENDING | P1 |

**LOS-F12 module gate:** Widget writes use the same repository and idempotency rules; sensitive content hidden by default.


### LOS-P15 — Recap

| Task ID | Work | Dependencies | Acceptance criterion | Status | Priority |
|---|---|---|---|---|---|
| LOS-F13-01 | Yearly/monthly/quarterly recap. | P07, P08, P09, P11, P12, P13 | Demonstrate Yearly/monthly/quarterly recap with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F13-02 | task totals. | P07, P08, P09, P11, P12, P13 | Demonstrate task totals with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F13-03 | streaks. | P07, P08, P09, P11, P12, P13 | Demonstrate streaks with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F13-04 | goals. | P07, P08, P09, P11, P12, P13 | Demonstrate goals with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F13-05 | finance. | P07, P08, P09, P11, P12, P13 | Demonstrate finance with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F13-06 | mood. | P07, P08, P09, P11, P12, P13 | Demonstrate mood with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F13-07 | wellness. | P07, P08, P09, P11, P12, P13 | Demonstrate wellness with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F13-08 | milestones. | P07, P08, P09, P11, P12, P13 | Demonstrate milestones with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F13-09 | animated stories. | P07, P08, P09, P11, P12, P13 | Demonstrate animated stories with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F13-10 | share cards. | P07, P08, P09, P11, P12, P13 | Demonstrate share cards with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F13-11 | PDF. | P07, P08, P09, P11, P12, P13 | Demonstrate PDF with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F13-12 | privacy filters. | P07, P08, P09, P11, P12, P13 | Demonstrate privacy filters with real records or platform behavior; verify module gate below | PENDING | P1 |
| LOS-F13-13 | archive. | P07, P08, P09, P11, P12, P13 | Demonstrate archive with real records or platform behavior; verify module gate below | PENDING | P1 |

**LOS-F13 module gate:** Real date-bounded statistics only; preview and approve shared fields; handle insufficient data.


### LOS-P16 — Backup/export

| Task ID | Work | Dependencies | Acceptance criterion | Status | Priority |
|---|---|---|---|---|---|
| P16-01 | Implement authenticated backup manifest and password KDF | P07, P08, P09, P10, P11, P12, P13, P15 | Implement authenticated backup manifest and password KDF completed with reviewable evidence; applicable phase gate: Portable encrypted recovery | PENDING | P1 |
| P16-02 | Stage restore with schema validation and atomic replacement | P07, P08, P09, P10, P11, P12, P13, P15 | Stage restore with schema validation and atomic replacement completed with reviewable evidence; applicable phase gate: Portable encrypted recovery | PENDING | P1 |
| P16-03 | Test corruption wrong password interruption and low storage | P07, P08, P09, P10, P11, P12, P13, P15 | Test corruption wrong password interruption and low storage completed with reviewable evidence; applicable phase gate: Portable encrypted recovery | PENDING | P1 |
| P16-04 | Implement free data export and complete deletion | P07, P08, P09, P10, P11, P12, P13, P15 | Implement free data export and complete deletion completed with reviewable evidence; applicable phase gate: Portable encrypted recovery | PENDING | P1 |

### LOS-P17 — Monetization

| Task ID | Work | Dependencies | Acceptance criterion | Status | Priority |
|---|---|---|---|---|---|
| P17-01 | Configure test ad IDs and consent | P03, P06 | Configure test ad IDs and consent completed with reviewable evidence; applicable phase gate: Isolated ads and billing | PENDING | P1 |
| P17-02 | Implement placement exclusions and frequency caps | P03, P06 | Implement placement exclusions and frequency caps completed with reviewable evidence; applicable phase gate: Isolated ads and billing | PENDING | P1 |
| P17-03 | Implement Play Billing purchase acknowledgement and restore | P03, P06 | Implement Play Billing purchase acknowledgement and restore completed with reviewable evidence; applicable phase gate: Isolated ads and billing | PENDING | P1 |
| P17-04 | Reconcile offline entitlement and expiry | P03, P06 | Reconcile offline entitlement and expiry completed with reviewable evidence; applicable phase gate: Isolated ads and billing | PENDING | P1 |
| P17-05 | Test canceled pending refunded and unavailable purchases | P03, P06 | Test canceled pending refunded and unavailable purchases completed with reviewable evidence; applicable phase gate: Isolated ads and billing | PENDING | P1 |
| P17-06 | Document backend-free fraud limitations | P03, P06 | Document backend-free fraud limitations completed with reviewable evidence; applicable phase gate: Isolated ads and billing | PENDING | P1 |

### LOS-P18 — Accessibility/localization

| Task ID | Work | Dependencies | Acceptance criterion | Status | Priority |
|---|---|---|---|---|---|
| P18-01 | Translate English and Hindi resources | P02, P03, P04, P05, P06, P07, P08, P09, P10, P11, P12, P13, P14, P15, P16, P17 | Translate English and Hindi resources completed with reviewable evidence; applicable phase gate: English/Hindi and accessible screens | PENDING | P1 |
| P18-02 | Audit all screens with TalkBack and large text | P02, P03, P04, P05, P06, P07, P08, P09, P10, P11, P12, P13, P14, P15, P16, P17 | Audit all screens with TalkBack and large text completed with reviewable evidence; applicable phase gate: English/Hindi and accessible screens | PENDING | P1 |
| P18-03 | Test tablet and small screen layouts | P02, P03, P04, P05, P06, P07, P08, P09, P10, P11, P12, P13, P14, P15, P16, P17 | Test tablet and small screen layouts completed with reviewable evidence; applicable phase gate: English/Hindi and accessible screens | PENDING | P1 |

### LOS-P19 — Security/performance

| Task ID | Work | Dependencies | Acceptance criterion | Status | Priority |
|---|---|---|---|---|---|
| P19-01 | Audit private data flows and SDK isolation | P16, P17, P18 | Audit private data flows and SDK isolation completed with reviewable evidence; applicable phase gate: Security and benchmark evidence | PENDING | P0 |
| P19-02 | Verify encryption and backup exclusions | P16, P17, P18 | Verify encryption and backup exclusions completed with reviewable evidence; applicable phase gate: Security and benchmark evidence | PENDING | P0 |
| P19-03 | Benchmark startup memory frames and download size | P16, P17, P18 | Benchmark startup memory frames and download size completed with reviewable evidence; applicable phase gate: Security and benchmark evidence | PENDING | P0 |
| P19-04 | Stress test 100000 transactions and 10000 tasks | P16, P17, P18 | Stress test 100000 transactions and 10000 tasks completed with reviewable evidence; applicable phase gate: Security and benchmark evidence | PENDING | P0 |
| P19-05 | Resolve critical and high security defects | P16, P17, P18 | Resolve critical and high security defects completed with reviewable evidence; applicable phase gate: Security and benchmark evidence | PENDING | P0 |

### LOS-P20 — Regression

| Task ID | Work | Dependencies | Acceptance criterion | Status | Priority |
|---|---|---|---|---|---|
| P20-01 | Execute all QA gates below | P19 | Execute all QA gates below completed with reviewable evidence; applicable phase gate: All QA gates passed | PENDING | P0 |
| P20-02 | Resolve regressions and rerun impacted tests | P19 | Resolve regressions and rerun impacted tests completed with reviewable evidence; applicable phase gate: All QA gates passed | PENDING | P0 |
| P20-03 | Record physical device evidence and release candidate commit | P19 | Record physical device evidence and release candidate commit completed with reviewable evidence; applicable phase gate: All QA gates passed | PENDING | P0 |

### LOS-P21 — Release preparation

| Task ID | Work | Dependencies | Acceptance criterion | Status | Priority |
|---|---|---|---|---|---|
| P21-01 | Configure secure release signing outside repository | P20 | Configure secure release signing outside repository completed with reviewable evidence; applicable phase gate: Signed AAB and store checklist; publication separate | PENDING | P0 |
| P21-02 | Build and verify signed AAB locally | P20 | Build and verify signed AAB locally completed with reviewable evidence; applicable phase gate: Signed AAB and store checklist; publication separate | PENDING | P0 |
| P21-03 | Prepare icon screenshots feature graphic and listing | P20 | Prepare icon screenshots feature graphic and listing completed with reviewable evidence; applicable phase gate: Signed AAB and store checklist; publication separate | PENDING | P0 |
| P21-04 | Prepare privacy policy terms and Data Safety | P20 | Prepare privacy policy terms and Data Safety completed with reviewable evidence; applicable phase gate: Signed AAB and store checklist; publication separate | PENDING | P0 |
| P21-05 | Verify current Play target API billing ads and consent rules | P20 | Verify current Play target API billing ads and consent rules completed with reviewable evidence; applicable phase gate: Signed AAB and store checklist; publication separate | PENDING | P0 |
| P21-06 | Obtain explicit publication authorization | P20 | Obtain explicit publication authorization completed with reviewable evidence; applicable phase gate: Signed AAB and store checklist; publication separate | PENDING | P0 |

## Supporting modules

| ID | Work | Phase | Acceptance | Status | Priority |
|---|---|---|---|---|---|
| LOS-F15 | Onboarding | P03 | Skip and resume; first activity persists | PENDING | P1 |
| LOS-F16 | Global search | P06 | Search enabled modules; locked data excluded | PENDING | P1 |
| LOS-F17 | Notifications | P04 | Opt-in, cancel, reschedule, reboot and quiet hours | PENDING | P1 |
| LOS-F18 | Backup/export/restore | P16 | Encrypted portable round-trip; interrupted restore preserves original | PENDING | P0 |
| LOS-F19 | Security | P01 | Keystore and authenticated encryption; final audit P19 | PENDING | P0 |
| LOS-F20 | Settings | P03 | Preferences persist; module toggles and themes apply | PENDING | P1 |
| LOS-F21 | Monetization | P17 | Billing restore and ad failure never block core | PENDING | P1 |
| LOS-F22 | Achievements | P05 | Derived from actual logs; no duplicate awards | PENDING | P1 |
| LOS-F23 | Localization/accessibility | P18 | English/Hindi, TalkBack, scaling and contrast | PENDING | P1 |
| LOS-F24 | Diagnostics/performance | P19 | Redacted logs and benchmark evidence | PENDING | P1 |
| LOS-F25 | Help/legal | P21 | Offline help and accurate privacy disclosures | PENDING | P1 |

## QA gates

| ID | Scenario | Required evidence | Status | Priority |
|---|---|---|---|---|
| QA-01 | Onboarding | Reproducible test case, expected/actual result, device or runner, commit and logs | PENDING | P0 |
| QA-02 | Restart and process death | Reproducible test case, expected/actual result, device or runner, commit and logs | PENDING | P0 |
| QA-03 | Airplane mode | Reproducible test case, expected/actual result, device or runner, commit and logs | PENDING | P0 |
| QA-04 | Task recurrence | Reproducible test case, expected/actual result, device or runner, commit and logs | PENDING | P0 |
| QA-05 | Notification scheduling | Reproducible test case, expected/actual result, device or runner, commit and logs | PENDING | P0 |
| QA-06 | Habit streak accuracy | Reproducible test case, expected/actual result, device or runner, commit and logs | PENDING | P0 |
| QA-07 | Finance arithmetic | Reproducible test case, expected/actual result, device or runner, commit and logs | PENDING | P0 |
| QA-08 | Diary encryption | Reproducible test case, expected/actual result, device or runner, commit and logs | PENDING | P0 |
| QA-09 | Vault security | Reproducible test case, expected/actual result, device or runner, commit and logs | PENDING | P0 |
| QA-10 | Goal progress | Reproducible test case, expected/actual result, device or runner, commit and logs | PENDING | P0 |
| QA-11 | Water and sleep calculations | Reproducible test case, expected/actual result, device or runner, commit and logs | PENDING | P0 |
| QA-12 | Life score | Reproducible test case, expected/actual result, device or runner, commit and logs | PENDING | P0 |
| QA-13 | Offline insights | Reproducible test case, expected/actual result, device or runner, commit and logs | PENDING | P0 |
| QA-14 | Widget consistency | Reproducible test case, expected/actual result, device or runner, commit and logs | PENDING | P0 |
| QA-15 | Recap generation | Reproducible test case, expected/actual result, device or runner, commit and logs | PENDING | P0 |
| QA-16 | Backup restore | Reproducible test case, expected/actual result, device or runner, commit and logs | PENDING | P0 |
| QA-17 | Interrupted restore | Reproducible test case, expected/actual result, device or runner, commit and logs | PENDING | P0 |
| QA-18 | Database migrations | Reproducible test case, expected/actual result, device or runner, commit and logs | PENDING | P0 |
| QA-19 | Purchase and restoration | Reproducible test case, expected/actual result, device or runner, commit and logs | PENDING | P0 |
| QA-20 | Ad failure | Reproducible test case, expected/actual result, device or runner, commit and logs | PENDING | P0 |
| QA-21 | Permission denial | Reproducible test case, expected/actual result, device or runner, commit and logs | PENDING | P0 |
| QA-22 | Accessibility and text scaling | Reproducible test case, expected/actual result, device or runner, commit and logs | PENDING | P0 |
| QA-23 | Tablet and small screen | Reproducible test case, expected/actual result, device or runner, commit and logs | PENDING | P0 |
| QA-24 | Low memory | Reproducible test case, expected/actual result, device or runner, commit and logs | PENDING | P0 |
| QA-25 | Timezone and DST | Reproducible test case, expected/actual result, device or runner, commit and logs | PENDING | P0 |
| QA-26 | Android release build | Reproducible test case, expected/actual result, device or runner, commit and logs | PENDING | P0 |
| QA-27 | Security regression | Reproducible test case, expected/actual result, device or runner, commit and logs | PENDING | P0 |
| QA-28 | End-to-end journey | Reproducible test case, expected/actual result, device or runner, commit and logs | PENDING | P0 |

## Evidence log

| Task | Commit | Test command / device | Expected | Actual | Result | Date |
|---|---|---|---|---|---|---|
| P00-03 | 6439a5e51a588a146e393d25f4170bfdac026282 | GitHub branches and recursive tree | Inspect pre-write workflow files | main only; tree contains only PRD and tracker; no workflow files | VERIFIED | 2026-12-17 |
| P00-04 | 6439a5e51a588a146e393d25f4170bfdac026282 | git hash-object LifeOS_PRD.md DEVELOPMENT_TRACKER.md (baseline) | Match remote blobs | Both hashes matched (see foundation decisions) | VERIFIED | 2026-12-17 |
| P00 foundation tooling | 4bcee8acffa04cdaba366441e1d929e9b2b7cd25 | python -m unittest discover -s tests -v | 7 tests pass | 7 passed using synthetic Flutter process | VERIFIED tooling only | 2026-12-17 |
| P00-11 | 4bcee8acffa04cdaba366441e1d929e9b2b7cd25 | python tools/bootstrap.py check | Flutter, Dart, JDK, Android SDK found | Java found; Flutter, Dart and Android SDK missing; exit 2 | BLOCKED | 2026-12-17 |
| P01-01 | 4bcee8acffa04cdaba366441e1d929e9b2b7cd25 | Flutter create | Generated and verified Android project | Not executed; SDK unavailable | BLOCKED | 2026-12-17 |

## Blocker and decision register

| ID | Issue | Resolution / owner | Status |
|---|---|---|---|
| D-01 | Name, pricing, score weights and screen count provisional | Product owner validation | OPEN |
| D-02 | No custom backend weakens entitlement verification | Review risk before P17 release | OPEN |
| D-03 | Physical devices and toolchain not yet verified | Establish baseline in P00/P01 | OPEN |
| D-04 | Dashboard and widget/backup integration spans phases | Verify source modules first; keep integration rows pending without blocking foundational phase work | OPEN |
| B-01 | Stale JVM proxy blocked Gradle; system Java lacked compiler | Correct local proxy/CA, `gradlew help` success; verified full Temurin 21.0.13.1+2 JDK and javac; remaining license/device constraints B-04/B-05 | RESOLVED |
| B-02 | Working name overlaps existing marketplace titles; trademark clearance and final namespace not established | Owner reviews brand and namespace before release; preliminary evidence in docs/FOUNDATION_DECISIONS.md | BLOCKED |
| D-05 | Master prompt moves initialization to P00 and replaces tracker status vocabulary | Treat native shell initialization as P00 prerequisite; P01 remains accountable for framework/database and verified build; statuses updated | RESOLVED |
| D-06 | Direct Git TLS error; repository connector accessible | Use Git data API and a dedicated branch, no forced update or CI | RESOLVED |
| D-07 | Owner requests P01 source despite unresolved P00 tooling | Implement source and host tests, retain P00/P01 phase gates; do not enable personal features or claim native verification | RESOLVED |
| B-03 | Missing native shell, lockfile and generated Drift source | Actual Flutter create, dependency resolution and Drift codegen succeeded; generated files committed | RESOLVED |
| B-04 | SDK Platform 35 required by locked JNI plugin; SDK license not accepted | Owner review and explicit acceptance, install required Android platform and CMake normally, retry debug build | BLOCKED |
| B-05 | ADB has no Android device or emulator; no emulator/system image or KVM available | Run prepared integration suite on fresh disposable emulator and conduct key-loss/restart acceptance | BLOCKED |

## LOS-P00 individual progress register — 2026-12-17

The evidence below concerns documents or tooling only; no app runtime or security mechanism is verified. Commit reference 4bcee8acffa04cdaba366441e1d929e9b2b7cd25 identifies the foundation implementation batch. This evidence-only update records the immutable foundation implementation commit.

| Task | Changed files | Verification commands / review | Actual result | Commit | Blocker / remaining work |
|---|---|---|---|---|---|
| P00-01 | docs/FOUNDATION_DECISIONS.md | Compare complete PRD, tracker and master prompt | Working scope retained; status/initialization conflicts recorded | 4bcee8acffa04cdaba366441e1d929e9b2b7cd25 | Review provisional product identity/pricing/weights/screen count with owner; no feature scope removed |
| P00-02 | docs/FOUNDATION_DECISIONS.md | Preliminary Google Play search | Similar names identified; no legal clearance established | 4bcee8acffa04cdaba366441e1d929e9b2b7cd25 | B-02; confirm trademark clearance before public release |
| P00-03 | docs/FOUNDATION_DECISIONS.md | GitHub branches, commit, recursive tree | Initial tree only 2 specification blobs; no workflows in tree | 4bcee8acffa04cdaba366441e1d929e9b2b7cd25 | Inspect again before each later push |
| P00-04 | DEVELOPMENT_TRACKER.md (updated), LifeOS_PRD.md (unchanged) | git hash-object on baseline files | Both blob hashes matched repository baseline | 6439a5e51a588a146e393d25f4170bfdac026282 | Maintain tracker and preserve PRD |
| P00-05 | ARCHITECTURE.md | Verify architecture, feature layers, module boundaries, persistence and migration sections | Document reviewed; no app architecture runtime verified | 4bcee8acffa04cdaba366441e1d929e9b2b7cd25 | Apply contracts during P01 |
| P00-06 | SECURITY_REQUIREMENTS.md | Verify threat model and key lifecycle, backup, privacy and failure gates | Document reviewed; no security implementation claimed | 4bcee8acffa04cdaba366441e1d929e9b2b7cd25 | Implement and verify P01, P10 and P16 controls |
| P00-07 | DESIGN_SYSTEM.md | Document review, Python relative luminance checks | Design specs and evaluated token pairs documented; rendered UI not tested | 4bcee8acffa04cdaba366441e1d929e9b2b7cd25 | Execute P02 component and accessibility tests |
| P00-08 | TEST_PLAN.md | Cross-check QA-01–QA-28 against tracker | All 28 gate references covered; app tests not run | 4bcee8acffa04cdaba366441e1d929e9b2b7cd25 | Execute phase and release tests |
| P00-09 | README.md, RELEASE_CHECKLIST.md, .gitignore | Review setup, release gates, secret and build-output exclusions | Documents and ignore rules present; release not authorized | 4bcee8acffa04cdaba366441e1d929e9b2b7cd25 | Complete P21 verification |
| P00-10 | ARCHITECTURE.md | Cross-check module contracts, dependencies and folder layout | Core and supporting modules specified; shared contracts documented | 4bcee8acffa04cdaba366441e1d929e9b2b7cd25 | Validate implementation and cross-module integrations |
| P00-11 | tools/bootstrap.py, tests/test_bootstrap.py, docs/FOUNDATION_DECISIONS.md | python -m unittest discover -s tests -v; python tools/bootstrap.py check | 7 synthetic tooling tests passed; actual preflight exit 2 | 4bcee8acffa04cdaba366441e1d929e9b2b7cd25 | B-01; install Flutter/Android SDK and verify versions and builds |
| P00-12 | ARCHITECTURE.md, docs/FOUNDATION_DECISIONS.md | Branch API creation and architecture review | Dedicated branch from main baseline; proposed architecture documented | 4bcee8acffa04cdaba366441e1d929e9b2b7cd25 | Owner review of remaining provisional choices and completion of B-01 |
| P01-01 | tools/bootstrap.py | Safe generation tested with synthetic process only; real Flutter create not executed | Initializer staged; no generated Flutter project or app ID validated | 4bcee8acffa04cdaba366441e1d929e9b2b7cd25 | B-01; honor P00 phase gate before P01 build and dependencies |

## LOS-P01 individual progress register — 2026-12-17

Source work was explicitly requested despite B-01. The phase is not verified. See [P01 implementation notes](P01_IMPLEMENTATION.md). The P01 source commit is c174d96c9aba3d380e47cc8fe7e38cf66db2cb20; this evidence-only update records the immutable source commit.

| Task | Changed files | Verification command / method | Actual result | Commit | Blocker / remaining work |
|---|---|---|---|---|---|
| P01-01 | pubspec.yaml; analysis_options.yaml; lib/main.dart; android_seed/; tools/prepare_android.py; tests/test_prepare_android.py | python tools/prepare_android.py; host materializer tests | Real preflight exit 2; four synthetic staging tests passed; Dart app source exists | c174d96c9aba3d380e47cc8fe7e38cf66db2cb20 | B-01/B-03: generate native shell/Gradle wrapper, verify provisional com.gauravprajapat.lifeos and debug build |
| P01-02 | pubspec.yaml; README.md; docs/P01_IMPLEMENTATION.md | Source review and package metadata; flutter pub get | Exact direct candidate pins authored; pub get not run; no lockfile | c174d96c9aba3d380e47cc8fe7e38cf66db2cb20 | B-01/B-03: verify compatible Flutter/Dart/Gradle/NDK, native assets, security and licenses, resolve lockfile |
| P01-03 | lib/app/; test/app/startup_test.dart | Source review; flutter test test/app | Riverpod composition owns DB; preferences stream/theme, key inspection, GoRouter informational routes and recovery source; tests not run | c174d96c9aba3d380e47cc8fe7e38cf66db2cb20 | B-01/B-03: compile and verify real navigation/startup/lifecycle/error redaction |
| P01-04 | lib/core/domain/repositories.dart; lib/core/database/preferences_repository.dart; test/core/domain/; test/core/database/preferences_repository_test.dart | Source review; Flutter domain/repository tests | Immutable domain contracts and transactional preferences implementation; Dart tests not run | c174d96c9aba3d380e47cc8fe7e38cf66db2cb20 | Verify codegen and repository tests, add feature-specific ports in later phases |
| P01-05 | lib/core/database/schema_v1.drift; app_database.dart; tests/test_database_schema.py | python -m unittest discover -s tests -p test_database_schema.py -v | 36 tables, 16 explicit indexes; 11 real SQLite tests passed including FK, uniqueness, BLOB types and integrity | c174d96c9aba3d380e47cc8fe7e38cf66db2cb20 | Verify Drift-generated DDL/native runtime and review metadata exposure; BLOB constraints do not authenticate data |
| P01-06 | lib/core/database/app_database.dart; test/core/database/; tests/test_database_schema.py | Host schema transaction/rollback/reopen/orphan tests; Flutter tests | Host SQLite checks passed; Drift clean creation, ledger, integrity and failure-safe version guards authored; actual Drift migration not run | c174d96c9aba3d380e47cc8fe7e38cf66db2cb20 | B-01/B-03: codegen, Dart migration/rollback and actual Android persistence; only v1 exists |
| P01-07 | lib/core/security/; android_seed/app/src/main/kotlin/; test/core/security/record_crypto_test.dart | Static channel/marker/AAD/envelope contract checks; Dart/Android tests | Native AES-GCM/Keystore wrapped DEK implementation, typed Dart channel and bounded envelope; no actual cryptographic runtime/device tests | c174d96c9aba3d380e47cc8fe7e38cf66db2cb20 | Verify native compile, vectors and interruption/key-loss behavior; independent fresh-store gate, rotation, nonce policy, lock/auth and streaming pending; keep private records disabled |
| P01-08 | lib/core/backup/backup_format.dart; FORMAT_V1.md; test/core/backup/ | Source review; Dart parser tests | Versioned bounded header/manifest and restore contract written; tests not run | c174d96c9aba3d380e47cc8fe7e38cf66db2cb20 | Backup encryption and portable staged restore P16; no production backup implementation or verified recovery |
| P01-09 | lib/core/permissions/; lib/core/errors/; lib/app/bootstrap/error_policy.dart; android_seed/app/src/main/res/xml/; tools/prepare_android.py; tests/test_security_wiring.py | Host permission/manifest and static channel/exclusion checks | Host static checks passed; explicit feature routes, deny broad permissions, backup exclusion rules, typed/redacted diagnostics source | c174d96c9aba3d380e47cc8fe7e38cf66db2cb20 | Verify actual merged Android manifest, backup/device transfer, permissions and release log audit |
| P01-10 | tests/; test/; docs/P01_IMPLEMENTATION.md | python -m unittest discover -s tests -v; python tools/bootstrap.py check; python tools/prepare_android.py | 25/25 host tests passed (11 real SQLite, 11 bootstrap/materializer, 3 static wiring); both SDK checks exit 2; Flutter/Dart tests, formatting, analysis and APK not run | c174d96c9aba3d380e47cc8fe7e38cf66db2cb20 | B-01/B-03: full local Flutter/Android verification and device security acceptance |

**Historical P01 gate (source-only batch):** 7 IMPLEMENTED, 3 BLOCKED, 0 VERIFIED. The host suite is verified only for its defined scope; no app runtime, Android cryptography or release claim. Source implementation does not unlock dependent production modules.

## LOS-P01 verification follow-up — 2026-12-17

Verification changeset: `ba836a02a2307e5922454bd62420ae75bc717def`. The earlier source-only register is historical. See [actual verification evidence](P01_VERIFICATION.md). The SDK and Gradle wrapper were installed and executed, Android source was materialized, dependencies resolved and locked, and Drift source generated. Verification scope remains host-only unless otherwise specified.

| Task | Latest evidence | Result / remaining work |
|---|---|---|
| P00-11 | Bootstrap inventory succeeded; Flutter 3.50.3, Dart 3.14.3, Android API 36, JDK 21, Gradle 9.5.0 | IMPLEMENTED; SDK license review, Gradle networking and device outstanding |
| P01-01 | Actual native Android shell generated with provisional app ID; wrapper SHA verified, overlay parity passed | VERIFIED source initialization; APK remains P01-10 |
| P01-02 | 101 resolved packages; checked lockfile; analyzer 14.7.0 resolves generator crash | VERIFIED package resolution; native assets/Android runtime and licenses pending |
| P01-03 | Riverpod/GoRouter and Material compile; 32/32 Flutter tests pass including navigation/recovery and real Riverpod repository integration | IMPLEMENTED; Android startup/lifecycle pending |
| P01-04 | Domain contracts and real Drift preferences tests executed on host | VERIFIED contracts and host regression only |
| P01-05 | Build runner succeeded; generated 36-table schema; 11 real SQLite host checks passed | VERIFIED host schema; Android persistence pending |
| P01-06 | Dart migration/rollback/reopen tests executed against verified bundled SQLite | IMPLEMENTED; Android migration/persistence pending |
| P01-07 | Materialized native adapter matches seed; Dart envelope/channel tests exercised | IMPLEMENTED; native compile, Keystore device crypto, key-loss/tamper and session gates pending |
| P01-08 | Backup format/parser regression tests executed; restore contracts only | VERIFIED format/contract scope; actual portable backup/restore remains P16 |
| P01-09 | 4 static security tests including seed/manifest parity passed | IMPLEMENTED; merged manifest, device permissions and release log audit pending |
| P01-10 | Formatter 24 files/0 changed; analysis no issues; 26/26 host Python checks passed; 32/32 Flutter tests passed against bundled host SQLite; Gradle build exits 1 before compilation | BLOCKED; no APK, native build or device acceptance |

**P01 gate at prior verification batch:** 5 VERIFIED (limited to their specified source/host task scope), 4 IMPLEMENTED, 1 BLOCKED. No P02 authorization. No private data enabled.

## LOS-P01B Android acceptance follow-up — 2026-12-17

Baseline commit `2effb7126242b62d21d79912fd448d4722497ffd`. See [P01B evidence and device instructions](P01B_ANDROID_ACCEPTANCE.md). P01 source/host status remains 5 verified, 4 implemented, 1 blocked; no app APK or runtime acceptance yet.

| Task | Actual result / acceptance gate | Status |
|---|---|---|
| P01B-01 | JVM HTTP 200; corrected local stale proxy; Gradle official artifact resolution and `gradlew help` BUILD SUCCESSFUL, 5 tasks | VERIFIED |
| P01B-02 | Full Temurin JDK 21.0.13.1+2 and javac verified; Platform 36/build-tools/NDK present; SDK platform 35 license missing for JNI; CMake pending | BLOCKED |
| P01B-03 | Owner Windows log at `3fcc927`: Gradle assembleDebug succeeded, app-debug.apk produced, adb install succeeded | VERIFIED on owner Windows for that commit |
| P01B-04 | Owner opened installed app and used setup/settings. Full Android startup/navigation integration suite not yet run | PARTIAL; Android integration pending |
| P01B-05 | Real staged DB creation, ledger, preferences reopen, rollback and unsupported version preservation acceptance tests added; not run on Android | IMPLEMENTED; Android test pending |
| P01B-06 | Real Keystore channel tests for initialization, round-trip, nonce difference, AAD mismatch, tamper and reinitialization refusal added; no emulator; key loss/restart pending | IMPLEMENTED; Android test pending |
| P01B-07 | Actual APK manifest/resources verifier built; 7 synthetic unit cases and two binary resource-only fixture APKs passed; owner APK not inspected | IMPLEMENTED; merged app manifest pending |
| P01B-08 | 32/32 Flutter host tests, 39/39 Python tests; clean analysis and formatting; SDK license and device gates unresolved | BLOCKED; P02 remains gated |

## Definition of done

- Real implementation; no placeholder production functionality.
- Applicable offline, security, migration, error and accessibility tests pass.
- Evidence and commit recorded; no unresolved critical defects.
- No private data in advertising or logs; free access to existing records and recovery.
- No CI, deployment or publication without explicit authorization.

## Next action

Complete remaining P01B verification: the owner Windows build succeeded, so verify its merged manifest and run database, restart, and device security acceptance on an approved disposable Android environment. The separate cloud SDK/JDK setup status is historical evidence, not a blocker to the verified Windows build. Resolve public branding B-02 before release. No P02 development until the foundation gate passes.


## Documentation package reconciliation — 2026-12-17

Planning snapshot: 17 December 2026 (IST) | Branch: `development/lifeos-foundation` | [Source commit](https://github.com/gauravprajapat-23/LifeOS/commit/c1c0148880dbfa04cd55a87febd7ea9bd7ebbd2e).

The tracker above preserves historical evidence. The introduction reflects the latest P01B follow-up, which resolves the earlier missing shell, lockfile and codegen blocker. No status changed during documentation preparation. Counts below include main task rows, support module rows, QA gates and P01B follow-ups (distinct IDs; not independent effort units).

| Status | Count |
| --- | --- |
| BLOCKED | 5 |
| IMPLEMENTED | 11 |
| PENDING | 261 |
| VERIFIED | 14 |

Use [PHASE_EXECUTION_PLAN.md](PHASE_EXECUTION_PLAN.md) for refined task-level gates and [QA_TRACKER.md](QA_TRACKER.md) for executable verification scenarios. Counts are not an estimate of product completion.

## P02/P03 source batch — design and offline preferences (2026-12-18 IST)

Owner directed source implementation to continue while Android verification is deferred. P01B/B-04/B-05 remain open and no phase is marked verified on that basis.

- P02-01: Material 3 Light/Dark/AMOLED palettes and System selection wired to persisted preferences. P02-02/03: responsive safe-area scaffold with bottom actions and shared status/notice component; complete form, dialog and navigation component coverage is pending.
- P03-01/04: skippable setup and settings, persisted presentation and module preferences using the existing Drift repository; setup provides optional-permission education without requesting permissions. English/Hindi setup copy present; full localization and accessibility remain open.
- P03-02/03: saved setup progress and return navigation are wired. Real first task/habit, product navigation shell and device/deep-link acceptance remain pending. No private module routes, ad or billing SDK, backend or schema changes.
- Source diff reviewed/whitespace checked. Flutter analysis, widget suite, Android runs, debug APK and CI not run during this development-only batch.

## P04/P05 source batch — local-day recurrence and habit progress (2026-12-18 IST)

- F02-05: bounded pure daily/weekly/monthly recurrence, Monday-anchored weekly intervals, local day keys stable across revisions. Missing monthly days are skipped. No repository insert or revision handling yet.
- F03-03/04/05/06/08/12: binary and integer threshold rules (positive and reduction), schedule-aware current/longest streak and completion-rate reducer. Rest dates are neutral; absent numeric logs are never treated as zero; elapsed-date rules are supplied per revision by future repository wiring. Incomplete current day is reported separately from elapsed misses.
- These engines are not yet called by the app. Private record storage, editable UI, first activity, reminders and Android verification remain pending. No tests, APK or CI run in this batch.

## P04/P05 source batch — encrypted title persistence (2026-12-18 IST)

- F02-01/F03-01: source adapter to create, read and rename task/habit titles in the existing tables using authenticated record envelopes, fixed table/record/field identities, session-lease checks, and compare-and-swap updates. Rejects duplicate IDs, stale edits and invalid or unsupported stored payloads; it cannot initialize a key.
- Not exposed to app routes or providers. Production lease implementation, schedule/log transactions, editor wiring, delete/duplicate/archive and recovery are pending. No schema/package changes, plaintext fallback or automatic activation.
- Source whitespace reviewed. No runtime tests, Android build, APK or CI executed.

## Parallel source batch — app lock, Planner, Habits and editor (2026-12-18 IST)

| Track | Source delivered | What still gates completion |
| --- | --- | --- |
| App lock / F19 | Generation-scoped leases, timeout, lifecycle revocation, stale prompt rejection and records/vault separation. | Real OS authenticator, screen/recents protection and acceptance. |
| Planner / F02-05 | Authenticated append-only schedule revisions and repeatable single-day occurrence insertion. | Reconciliation, editor wiring and reminders. |
| Habits / F03-05/06/12 | Encrypted observations, immutable original revision reads, v1 schedule payload codec. | Schedule revision writer, corrections and screens. |
| Editor / F02-01, F03-01 | Source-only task/habit title form with guarded read/save, save retry, conflict message and draft clearing on lock. | Private route/provider composition and full task/habit fields. |

Status: source in progress only. Private screens are not routable; no bypass, fake authenticator, generated key or plaintext fallbacks. Android acceptance, tests, APK and CI were not run per current instruction.

## Parallel source batch — completion, Habit revisions and Android auth port

- F02-13: read existing occurrences and explicitly mark complete/reopen; encrypted v2 status/revision, v1 pending compatibility and stale-write guard. Older development builds cannot read new occurrence v2 records, and this storage must remain unreachable until verified.
- F03-03: guarded encrypted Habit schedule edits, append-only revisions with expected-head checking; reject changes that would rewrite logged dates.
- F19: Android 11+ system BiometricPrompt bridge and Dart adapter source; fail closed below API 30, during backgrounding, or when permission is missing. No manifest/feature activation; integration and device verification remain open.
- Source integration only. Android/device tests, APK, CI, app route exposure and main changes were not performed.

## P04–P06 parallel source batch — atomic creation, reminder rules, and daily summaries

- F02-01/F03-01: source use case saves a private task/habit title and its first encrypted schedule revision in one shared Drift transaction. The caller must retain opaque IDs and reconcile if commit status is unknown or a session locked immediately after commit. Editors and routes are not wired.
- P04-01/P04-02: pure reminder reconciliation with stable Android IDs, a generation fence, duplicate-safe commands, exact-to-inexact fallback, and quiet hours spanning midnight. No notification content, durable command worker, permission UI, reboot/timezone listeners or native alarms yet. P04-03 stays pending because no tests were run.
- F01-02/F01-03: core daily Planner/Habit projections require a complete authenticated input snapshot; duplicates and wrong dates fail closed. Missing observations are not assumed to be zero. Database summary ports and cards remain unwired.
- Source-only work; no schema, route or permission changes. No Flutter/Android testing, APK, CI, publishing or main changes.


## P04–P06 / F19 source batch — schedule edits, Habit dashboard reads, private access

- F02-01/F02-05 and F03-01/F03-03: editing an existing schedule and optionally renaming its task or habit now share a single database transaction. Stale revisions reject the edit; an uncertain commit or lease loss requires reloading before any retry. No scheduling UI or reminder side effects are connected.
- F01-03/F01-12: encrypted Habit summary reader uses a bounded consistent day snapshot and the original schedule revision for recorded observations. Missing observations are not zero; coverage overflow is unavailable, not a partial total. Planner summary enumeration and dashboard providers/cards remain open.
- F19: staged composition requires a live system-auth session and an existing ready Keystore before granting a record lease. Vault authentication is separate and cannot issue a data lease. Nothing is registered in startup, native app, or router.
- Source-only batch. No Flutter or Android verification, APK, CI, main changes or private data routes. All Android/security acceptance gates remain open.


## P04–P06 source batch — Planner day reads, editor actions and reminder commands

- F01-02/F01-12: authenticated Planner day queries count due recurrences even before a pending occurrence is materialized. Past-day outstanding counts are for that date, not all-history. Coverage overflow or bad data makes the result unavailable; dashboard cards, local-date rollover and Android acceptance remain open.
- F02-01/F03-01: an inactive Task/Habit editor controller submits immutable drafts using the encrypted create/edit operations and original lease. Duplicate taps are blocked and conflict or uncertain commit requires reload. Forms, routes and end-to-end behavior remain unwired.
- P04-01/P04-02: source-only reminder command runner uses a required journal port before OS mutations, checks generation/epoch and retains ambiguous ID ownership for recovery. Concrete journal, Android alarm driver, permissions, startup/reboot recovery and tests remain open.
- Source and branch diff reviewed. No app routes enabled, schema changed, Flutter/Android tests run, APK built or GitHub Actions triggered. Main unmodified; acceptance statuses stay pending.


## P04/P06/P11 source batch — private dashboard, recurring task form and Water totals

- F01-01/02/03/12: staged Today screen binds the existing Planner/Habit readers to the approved private-access runtime, clears counts on lock, backgrounding or date rollover, and displays loading/unavailable distinctly from a real zero. Not attached to navigation or an active provider.
- F02-01/F02-05: staged create-only repeating-task form validates local dates and daily/weekly/monthly intervals. It submits the task and first schedule in one transaction and clears the form on lock. Existing task editing, Habit form and route integration remain separate.
- F09-04/F09-06/F09-07: domain source converts exact integer mL/litres and derives bounded local-day totals from actual logs, with optional user-set goals and no recommended intake. Storage, history UI, reminders and Android acceptance remain pending.
- Reminder delivery is still inactive: current schema has no durable command/ownership journal, so this batch does not repurpose encrypted reminder payloads or add an unverified migration. No routes enabled, tests/build/APK/CI run or main changed.


## P05/P09/P11 source batch — secure quick logging, Water storage and numeric goals

- F03-05/F03-12: staged Habit quick-log action locks each attempt to the original authenticated effective schedule revision and protects the save with an outer write transaction. Blank is not zero. Conflict, lease loss or uncertain outcome requires reopening rather than replay. No Habit form or route connected.
- F09-02/F09-06: staged Water storage encrypts amount and original local date in the existing table, authenticates bounded pages, and supports exact same-ID retries only when saved values match. Opaque ID pages are not chronological history; full historical summaries, edits, goals and UI remain open.
- F06-03/F06-05: exact manual numeric-goal projection totals actual committed entries with stable source deduplication and inclusive local deadlines. No synthetic progress, currency mixing, persisted goals, savings linkage or UI.
- No release paths, schema, permissions or private routes enabled. Source reviewed; no Flutter/Android tests, APK, Actions or main changes.


## Overnight handoff — Habit form, complete bounded Water history and Sleep duration

- F03-05/F03-12: staged Habit quick-log form accepts an explicit binary answer or non-negative integer, keeps blank distinct from zero, clears the draft on lock, and requires a new read after conflicting or uncertain outcomes. Uses the prepared authenticated action; no route or new write path.
- F09-06/F09-07: encrypted Water history authenticates one consistent, bounded SQLite snapshot for exact local-day totals. More than 500 candidate rows returns unavailable rather than partial totals; no date index exposing wellness metadata. Per-day goals are supplied by the caller and are not yet stored.
- F10-01/F10-02/F10-06/F10-08: pure Sleep interval duration uses explicit UTC endpoints and recorded offsets, groups by recorded wake day, distinguishes naps, and rejects conflicting duplicate or overlapping entries. No timezone resolution, persistence, UI or medical interpretation.
- Overnight source scope includes offline settings/setup, staged private access, encrypted Planner/Habit data and the staged Today screen, offline reminder planning, Water history and numeric-goal calculation. Private routes, alarm driver/journal, additional app modules, portable recovery, and end-to-end security/product validation remain open. Source-only status, not APK or release readiness.
- Next safe integration gate: exact current-head Flutter checks and P01B Android acceptance after verification is authorized; on a disposable environment verify startup, SQLite, Keystore and manifest. Validate Planner/Habit/app lock separately before enabling routes. No tests/build/APK/CI or main change in this batch.


## P04/P11 source batch — existing-task editing, Water quick-add and encrypted Sleep storage

- F02-01/F02-05: load an existing task title and authenticated schedule head in one database snapshot. The staged edit source keeps original revision tokens and preserves frequency, weekday selection, end and recurrence anchor; only title, interval and effective date can be changed through this slice. Edit form/navigation and on-device behavior are still pending.
- F09-02: staged Water Quick Add controller requires the approved private-access runtime, keeps only an opaque pending ID after lock, and checks existence before accepting a fresh save when the old result is uncertain. Exact retries under the same lease retain authored data and ID. Input form, process-death reconciliation and quantity/goal UI remain pending.
- F10-01/F10-06/F10-08: existing-table Sleep source encrypts UTC intervals with original zone metadata, rejects overlap/conflicting retries, and reads bounded authenticated day totals. The 2,000-session cap fails explicitly instead of showing a partial total. No sleep editor, route or native/platform acceptance yet.
- Source diff only. No migrations or changed permissions, no private routes enabled, no Flutter/Android tests, APK, CI or main changes.

## P04/P11 staged entry screens — 2026-12-18

- LOS-F02-01/F02-05: the existing repeating-task editor opens one authenticated title/schedule snapshot. It requires a new effective date, preserves frequency, anchor, end and weekdays, clears input on lock, and requires a fresh read after conflict or uncertain save. Existing recurrence data is not rewritten retroactively. Full Planner CRUD/navigation remains open.
- LOS-F09-02/F09-04: the private Water Quick Add panel converts mL/L exactly, clears input on lock or background and distinguishes checking a previous write from retrying the same entry. Its controller must outlive a panel while a save is unconfirmed. Process-death recovery, goals, presets and live integration remain open.
- LOS-F10-01/F10-06/F10-08: staged Sleep entry controller uses only an approved private lease, requires explicit UTC endpoints with independently resolved timezone metadata, clears the draft on lock and retries only the same immutable entry within an approved session. There is no Sleep input route, persisted draft recovery or device evidence; the 2,000-session source cap is unchanged.
- Reviewed exact source and Git object scope only. No private routes/providers activated, no schema or permission changes, no Flutter/Android test, APK or CI. P01B and feature acceptance remain open.

## P03/P11 source follow-up — shell language and interrupted Sleep save

- LOS-F20/F23: persisted English/Hindi/System preference now controls custom text on the active device setup, privacy, unavailable-page, and setup recovery states. System mode observes platform locale changes without rebuilding the router. This is custom shell copy, not Flutter Material-wide or all-module localization.
- LOS-F10-01/F10-08: a Sleep save interrupted by lock clears input and preserves only an opaque ID in the owner-scoped controller. A fresh approved lease can check one authenticated row; a found record establishes presence only, not a match to the discarded draft. Corrupt/unreadable results do not unblock a new save. No process-death recovery, schema change, route activation, new permissions, or verification of native protection. The existing capped scan for Sleep creation/day totals is unchanged.
- Git source review and scope only. No Flutter or Android testing, APK, CI, or main changes. P01B, real device accessibility and feature acceptance remain open.

## P04/P11 development handoff — selected Planner state, Water history, manual Sleep

- LOS-F02-02/F02-05: staged Planner completion opens an authenticated snapshot for one chosen task/day, checks schedule and occurrence versions and uses an explicit complete or reopen action. First materialization and first completion share a transaction; rejected or uncertain actions require a fresh read. No calendar screen, general task CRUD, notification wiring or native transaction acceptance.
- LOS-F09-04/F09-06: staged Water history shows 7 or 30 recorded local days in exact mL or L. Locked, unavailable, over-capacity and no-entry states are distinct. No goals or inferred intake; the existing 500-row whole-store limit remains. No navigation or real-device verification.
- LOS-F10-01/F10-02/F10-08: staged private Sleep form takes explicit local date, time and numeric UTC offset at each endpoint, validates ordering as UTC, and chooses main sleep or nap. Offsets are fixed evidence, not a guessed named timezone; same-entry retry and post-unlock confirmation use the existing controller. No IANA picker, private route, goal/trend/notes or native validation.
- Development only. Neither private activation nor Flutter/Android tests, APK, CI, deployment, or main change was performed. P01B still requires the licensed Android toolchain, a built APK, and disposable device startup/SQLite/Keystore/manifest evidence before wider rollout. P02 acceptance and the remaining PRD features stay open.

## Source follow-up — setup recovery and Today cards

- P02-03/P03: Setup and Settings now retry a failed database open separately from a failed preferences read. A healthy database remains open on a preferences-only retry. Widget cases for both scenarios were added but not run.
- P06-01/P06-02: The staged Today screen retries Planner and Habits independently, retains the successful card, and rejects callbacks from superseded reads. App-owned card copy follows English/Hindi/System preference; the date still uses the app's Material locale.
- Source review only. No private routes were enabled and no schema, key, or permission behavior changed. Flutter and Android checks, APK, CI, and deployment were not run. P01B and dashboard acceptance remain open.

## Flutter 3.47.4 build recovery

- Restored the reminder runner class terminator and removed invalid const calls from the staged Planner forms. Added a Flutter compilation guard for those inactive forms and a stale reminder no-dispatch regression.
- Preserved the branch's updated `test_api` 0.7.12 lock entry, matching Flutter 3.47.4 and the official package archive checksum. Preserved existing formatting edits.
- Removed the unavailable framework biometric error constant without changing platform/user cancellation, lockout handling, or fail-closed handling for other errors. No private route, permission or authenticator registration was enabled.
- Dart 3.13.3 parsed project sources and the standalone stale-plan check passed. The Windows Gradle rebuild and Android P01B remain open. No CI or deployment.


## Setup, Home and preference recovery

- Completed or skipped setup opens a separate public Home. The setup entry remains for new/incomplete onboarding; the device-storage diagnostic is now a separate screen. Settings remains reachable from Home.
- If preferences cannot be read, show Retry instead of treating it as a new install. Retry does not write or reset preferences. The selection count reflects the saved preference snapshot. Switches are explicitly preferences only, not access to private modules.
- No private record routes, lock rules, permissions, or schema changed. No new Android or CI run. The prior owner APK does not establish acceptance for this Home change.

- Combined Flutter 3.47.4 host acceptance: locked offline resolution succeeded, strict analyzer reported no issues (19 lint suggestions removed), and all 40 tests passed, including complete setup, skip, saved Settings selections, and non-destructive preference retry. Private route acceptance remains pending.
