# LifeOS phase execution plan

Planning snapshot: 17 December 2026 (IST) | Branch: `development/lifeos-foundation` | [Source commit](https://github.com/gauravprajapat-23/LifeOS/commit/c1c0148880dbfa04cd55a87febd7ea9bd7ebbd2e).

This plan expands the original tracker without replacing it. Original phase prerequisites remain binding; additional task dependencies below are sequencing refinements, not approvals. Feature task details also appear in FEATURE_ACCEPTANCE.md. For each verified baseline row retain its original scoped evidence; no new checks were run. Proposed roles are not assignments.

Work in batches of 2–3 independent tasks, single migration owner, shared contracts frozen before parallelizing. Each task: review source, implement, unit/widget/domain tests, actual platform tests where relevant, record result and SHA, resolve blockers, update tracker.

## LOS-P00 — Product foundation

**Entry:** None. **Exit:** Approve scope and repository documentation. **Status:** IN_PROGRESS.

| Task ID | Work | Original prerequisites | Additional sequencing | Acceptance evidence | Status | Priority |
| --- | --- | --- | --- | --- | --- | --- |
| P00-01 | Approve PRD and resolve scope ambiguities | None | Phase prerequisites | Owner signs working scope, assumptions and open decisions | IMPLEMENTED | P0 |
| P00-02 | Check name and trademark | None | Phase prerequisites | Brand and namespace review recorded; legal clearance before release | BLOCKED | P0 |
| P00-03 | Inspect repository and workflows before writes | None | Phase prerequisites | Read-only branch/tree/workflow inspection with SHA | VERIFIED | P0 |
| P00-04 | Commit PRD and tracker | None | Phase prerequisites | PRD and tracker committed and hash matches | VERIFIED | P0 |
| P00-05 | Create architecture document | None | Phase prerequisites | Architecture reviewed against all F01–F25 contracts | VERIFIED | P0 |
| P00-06 | Create security requirements | None | Phase prerequisites | Threat model, encryption, recovery and permissions review recorded | VERIFIED | P0 |
| P00-07 | Create design system document | None | Phase prerequisites | Design token contrast and screen patterns documented | VERIFIED | P0 |
| P00-08 | Create test plan | None | Phase prerequisites | QA-01–28 mapped to acceptance scenarios | VERIFIED | P0 |
| P00-09 | Create release checklist and README | None | Phase prerequisites | README and release gate documentation present | VERIFIED | P0 |
| P00-10 | Define module contracts and dependency graph | None | Phase prerequisites | Cross-module dependency contracts reviewed | VERIFIED | P0 |
| P00-11 | Verify Flutter Android SDK and JDK | None | Phase prerequisites | SDK, JDK compiler, licenses, Gradle and real build evidence | IMPLEMENTED | P0 |
| P00-12 | Approve architecture and branch strategy | None | Phase prerequisites | Owner approves branch and architecture decisions | IMPLEMENTED | P0 |

## LOS-P01 — Flutter and database

**Entry:** P00. **Exit:** Local build, migration and encryption foundation. **Status:** IN_PROGRESS.

| Task ID | Work | Original prerequisites | Additional sequencing | Acceptance evidence | Status | Priority |
| --- | --- | --- | --- | --- | --- | --- |
| P01-01 | Initialize Flutter project and package ID | P00 | Phase prerequisites | Generated Flutter shell and provisional app ID verified | VERIFIED | P0 |
| P01-02 | Pin compatible dependencies and lockfile | P00 | Phase prerequisites | Resolved lockfile reproducible; dependency review recorded | VERIFIED | P0 |
| P01-03 | Set up Riverpod and GoRouter | P00 | Phase prerequisites | Provider bootstrap, ready/error/lock states and GoRouter back navigation on Android | IMPLEMENTED | P0 |
| P01-04 | Define domain repository interfaces | P00 | Phase prerequisites | Pure-Dart ports and actual preference repo tests | VERIFIED | P0 |
| P01-05 | Create SQLite schema with foreign keys and indexes | P00 | Phase prerequisites | Generated 36-table schema and constraints tested on host | VERIFIED | P0 |
| P01-06 | Implement migration runner and transaction tests | P00 | P01-05 | Clean creation, migration ledger, rollback, reopen and unsupported version preserved on Android | IMPLEMENTED | P0 |
| P01-07 | Implement Keystore key lifecycle and authenticated encryption | P00 | Phase prerequisites | Native Keystore real AEAD, tamper, key-loss, nonce and lifecycle tests | IMPLEMENTED | P0 |
| P01-08 | Define encrypted backup format and restore staging contract | P00 | Phase prerequisites | Header/parser and restore contract reviewed and tested; no backup claim | VERIFIED | P0 |
| P01-09 | Configure permission and logging policies | P00 | Phase prerequisites | Real merged manifest, backup exclusions, log redaction and permissions verified | IMPLEMENTED | P0 |
| P01-10 | Run local analyze test and debug build | P00 | P01-01 through P01-09 | Clean format/analyze/unit and host suites plus debug APK and Android acceptance | BLOCKED | P0 |

### P01B — Android acceptance (required, blocked)

| Task | Prerequisite | Execution / acceptance | Baseline status |
| --- | --- | --- | --- |
| P01B-01 | JDK/proxy | Already verified: official Gradle artifacts; gradlew help success | VERIFIED |
| P01B-02 | B-04 owner acceptance | Install Platform 35 and CMake; inventory and doctor confirm toolchain | BLOCKED |
| P01B-03 | P01B-02 | Run local flutter build apk --debug --no-pub; verify nonempty APK and checksum | BLOCKED |
| P01B-04 | P01B-03 + B-05 | Prepared integration suite, fresh disposable emulator; actual startup and back navigation | IMPLEMENTED; Android test pending |
| P01B-05 | P01B-04 | Suite creates staged DB, ledger, FK; reopen/rollback/version guard plus restart | IMPLEMENTED; Android test pending |
| P01B-06 | P01B-04 | Real Keystore test, distinct nonce, wrong AAD/tag refusal; cold restart and key-loss isolated tests | IMPLEMENTED; Android test pending |
| P01B-07 | P01B-03 | Run actual APK manifest verifier; confirm device permission/backup behavior | IMPLEMENTED; merged app manifest pending |
| P01B-08 | All P01B gates + P00 gate | Re-run host tests and consolidate native evidence; unblock P02 only when accepted | BLOCKED; P02 remains gated |

See [original Android acceptance instructions](https://github.com/gauravprajapat-23/LifeOS/blob/c1c0148880dbfa04cd55a87febd7ea9bd7ebbd2e/docs/P01B_ANDROID_ACCEPTANCE.md). Do not use acceptance suite on real user data. No SDK license bypass.

## LOS-P02 — Design system

**Entry:** P01. **Exit:** Accessible reusable components. **Status:** PENDING.

| Task ID | Work | Original prerequisites | Additional sequencing | Acceptance evidence | Status | Priority |
| --- | --- | --- | --- | --- | --- | --- |
| P02-01 | Define Material 3 tokens and themes | P01 | Phase prerequisites | Material3 theme tokens for three themes, contrast verified | PENDING | P1 |
| P02-02 | Build reusable buttons inputs cards dialogs and navigation | P01 | Phase prerequisites | Buttons, inputs, cards/dialogs/nav support keyboard and semantics | PENDING | P1 |
| P02-03 | Implement empty loading error denied and recovery components | P01 | Phase prerequisites | All six states rendered with retry and meaningful message | PENDING | P1 |
| P02-04 | Test contrast text scaling and adaptive layouts | P01 | Phase prerequisites | Contrast, font scaling and phone/tablet screenshots and tests pass | PENDING | P1 |

## LOS-P03 — Onboarding/navigation

**Entry:** P01, P02. **Exit:** Offline first-success flow. **Status:** PENDING.

| Task ID | Work | Original prerequisites | Additional sequencing | Acceptance evidence | Status | Priority |
| --- | --- | --- | --- | --- | --- | --- |
| P03-01 | Skippable onboarding and module selection | P01, P02 | Phase prerequisites | Skip/reenter module selection without account or network | PENDING | P1 |
| P03-02 | Persist preferences and first activity | P01, P02 | Phase prerequisites | Preferences and first actual task/habit saved through shared repository | PENDING | P1 |
| P03-03 | Implement navigation and back behavior | P01, P02 | Phase prerequisites | Shell and deep links/back handle locked or disabled routes | PENDING | P1 |
| P03-04 | Implement settings and permission education | P01, P02 | Phase prerequisites | Settings changes persist; denied/inapplicable permissions do not block | PENDING | P1 |

## LOS-P04 — Planner/reminders

**Entry:** P01, P02, P03. **Exit:** Persistent tasks and reliable scheduling. **Status:** PENDING.

| Task ID | Work | Original prerequisites | Additional sequencing | Acceptance evidence | Status | Priority |
| --- | --- | --- | --- | --- | --- | --- |
| P04-01 | Implement notification scheduler with stable IDs | P01, P02, P03 | Phase prerequisites | Stable reminder IDs stored; repeated reconciliation no duplicates | PENDING | P1 |
| P04-02 | Reconcile reboot timezone and permission changes | P01, P02, P03 | P04-01 | Device reboot/timezone/permission change repeats only eligible schedules | PENDING | P1 |
| P04-03 | Test quiet hours and notification cancellation | P01, P02, P03 | P04-01 | Quiet hours midnight crossover, cancellation and reschedule pass on device | PENDING | P1 |
| LOS-F02-01 | Task CRUD and duplicate. | P01, P02, P03 | Phase prerequisites | Create/edit/delete/duplicate task; duplicate has distinct ID; restart persists | PENDING | P1 |
| LOS-F02-02 | day/week/month calendar. | P01, P02, P03 | Phase prerequisites | Navigate day/week/month across year boundary with matching occurrences | PENDING | P1 |
| LOS-F02-03 | priorities. | P01, P02, P03 | Phase prerequisites | Change priority and sort; verify saved value | PENDING | P1 |
| LOS-F02-04 | subtasks. | P01, P02, P03 | Phase prerequisites | Add/check/delete subtasks; counts and parent state consistent | PENDING | P1 |
| LOS-F02-05 | recurrence. | P01, P02, P03 | Phase prerequisites | Generate occurrences twice; exactly one per schedule key; edit preserves history | PENDING | P1 |
| LOS-F02-06 | categories/tags/colors. | P01, P02, P03 | Phase prerequisites | Create assign rename delete category/tag; filter matches and contrast passes | PENDING | P1 |
| LOS-F02-07 | due dates. | P01, P02, P03 | Phase prerequisites | Date/time editable; all-day and timezone semantics preserved | PENDING | P1 |
| LOS-F02-08 | local notifications. | P01, P02, P03 | P04-01/02/03 | Grant/deny permission; schedule/cancel real reminder with stable ID | PENDING | P1 |
| LOS-F02-09 | overdue management. | P01, P02, P03 | Phase prerequisites | Overdue uses injected clock; completed task excluded | PENDING | P1 |
| LOS-F02-10 | snooze/reschedule. | P01, P02, P03 | Phase prerequisites | Snooze/reschedule replaces old OS schedule without duplicate | PENDING | P1 |
| LOS-F02-11 | notes/attachments. | P01, P02, P03 | Phase prerequisites | Save note and private imported attachment; lifecycle and deletion verified | PENDING | P1 |
| LOS-F02-12 | search/filter/sort. | P01, P02, P03 | Phase prerequisites | Search/filter/sort combination yields expected paginated results | PENDING | P1 |
| LOS-F02-13 | completion history. | P01, P02, P03 | Phase prerequisites | Complete/reopen recurring occurrence; history remains intact | PENDING | P1 |
| LOS-F02-14 | reports. | P01, P02, P03 | Phase prerequisites | Report totals match fixture time window | PENDING | P1 |
| LOS-F02-15 | drag scheduling. | P01, P02, P03 | Phase prerequisites | Drag with alternative accessible move; persisted date and reminder update | PENDING | P1 |
| LOS-F02-16 | optional device calendar. | P01, P02, P03 | Phase prerequisites | Opt-in calendar; deny/revoke leaves local planner usable; dedup import | PENDING | P2 |

## LOS-P05 — Habits

**Entry:** P01, P02, P03. **Exit:** Schedule-aware streaks. **Status:** PENDING.

| Task ID | Work | Original prerequisites | Additional sequencing | Acceptance evidence | Status | Priority |
| --- | --- | --- | --- | --- | --- | --- |
| LOS-F03-01 | Custom habits. | P01, P02, P03 | Phase prerequisites | Create custom habit; edit/archive preserves logs | PENDING | P1 |
| LOS-F03-02 | templates. | P01, P02, P03 | Phase prerequisites | Instantiate template with new ID, editable settings | PENDING | P1 |
| LOS-F03-03 | custom frequency. | P01, P02, P03 | Phase prerequisites | Weekly/custom frequencies generate intended scheduled days | PENDING | P1 |
| LOS-F03-04 | positive/reduction habits. | P01, P02, P03 | Phase prerequisites | Positive completion and reduction limit evaluated as configured | PENDING | P1 |
| LOS-F03-05 | numeric and binary tracking. | P01, P02, P03 | Phase prerequisites | Binary toggle and numeric log validate units and bounds | PENDING | P1 |
| LOS-F03-06 | current/longest streak. | P01, P02, P03 | Phase prerequisites | Fixture with misses/rests/revision gives expected current and longest streak | PENDING | P1 |
| LOS-F03-07 | heatmap. | P01, P02, P03 | Phase prerequisites | Calendar heatmap derives log values with legend and accessible alternative | PENDING | P1 |
| LOS-F03-08 | completion rate. | P01, P02, P03 | Phase prerequisites | Completion rate denominator scheduled applicable days only | PENDING | P1 |
| LOS-F03-09 | reminders. | P01, P02, P03 | P04 scheduler | Reminder opt-in, edit and cancel stable schedule | PENDING | P1 |
| LOS-F03-10 | badges. | P01, P02, P03 | Phase prerequisites | Award once from actual qualifying record, no duplicate on restart | PENDING | P1 |
| LOS-F03-11 | pause/archive. | P01, P02, P03 | Phase prerequisites | Pause/archive removes future schedule while preserving history | PENDING | P1 |
| LOS-F03-12 | rest days. | P01, P02, P03 | Phase prerequisites | Rest day is neutral, not missed or falsely completed | PENDING | P1 |
| LOS-F03-13 | monthly reports. | P01, P02, P03 | Phase prerequisites | Monthly report matches fixture including schedule edits | PENDING | P1 |
| LOS-F03-14 | recovery suggestions. | P01, P02, P03 | Phase prerequisites | Suggestion explains actual pattern; insufficient data suppressed | PENDING | P1 |

## LOS-P06 — Dashboard

**Entry:** P04, P05. **Exit:** Reactive core dashboard; later cards gated by their modules. **Status:** PENDING.

| Task ID | Work | Original prerequisites | Additional sequencing | Acceptance evidence | Status | Priority |
| --- | --- | --- | --- | --- | --- | --- |
| P06-01 | Integrate planner and habit cards | P04, P05 | Phase prerequisites | Planner and habit cards derive live committed records | PENDING | P1 |
| P06-02 | Gate unavailable modules without fake data | P04, P05 | Phase prerequisites | Hidden/disabled/unavailable cards no invented numbers | PENDING | P1 |
| P06-03 | Integrate remaining cards as their dependencies complete | P04, P05 | P07/P08/P09/P11/P12/P13 as applicable | Integrate each remaining card only after its source module gate; core milestone separate | PENDING | P1 |
| LOS-F01-01 | Greeting/date. | P04, P05 | Phase prerequisites | Date changes at local midnight; locale formats date correctly | PENDING | P1 |
| LOS-F01-02 | task summary. | P04, P05 | Phase prerequisites | Create/complete overdue and due tasks; counts match queries | PENDING | P1 |
| LOS-F01-03 | habit summary. | P04, P05 | Phase prerequisites | Log scheduled habits; completed and due counts update | PENDING | P1 |
| LOS-F01-04 | life score. | P04, P05; integration P12 | P12 | Show score and coverage, unavailable with no samples; depends P12 | PENDING | P1 |
| LOS-F01-05 | water/sleep summary. | P04, P05; integration P11 | P11 | Log water/sleep; display exact daily amounts/duration; depends P11 | PENDING | P1 |
| LOS-F01-06 | expense/budget summary. | P04, P05; integration P08 | P08 | Currency-separated period totals and budget status match ledger; depends P08 | PENDING | P1 |
| LOS-F01-07 | upcoming events. | P04, P05; integration P09 | P09 | Upcoming events sorted by next occurrence; depends P09 | PENDING | P1 |
| LOS-F01-08 | reorder/hide cards. | P04, P05 | Phase prerequisites | Reorder and hide, restart; order and visibility persist | PENDING | P1 |
| LOS-F01-09 | quick add. | P04, P05 | Phase prerequisites | Quick add writes exactly once using each enabled source repository | PENDING | P1 |
| LOS-F01-10 | morning/evening check-in. | P04, P05 | Phase prerequisites | Morning/evening check-ins persist by local date without duplicates | PENDING | P1 |
| LOS-F01-11 | offline insights. | P04, P05; integration P13 | P13 | Show only eligible locally computed insights with reason/range; depends P13 | PENDING | P1 |
| LOS-F01-12 | reactive refresh. | P04, P05 | Phase prerequisites | Subscribe to committed records; edit/delete updates without reopening | PENDING | P1 |

Core-ready milestone is based on verified task and habit cards; remaining integration tasks remain PENDING until upstream sources finish. Do not falsely close the whole phase or create a circular dependency for P12/P13.

## LOS-P07 — Diary/mood

**Entry:** P01, P02, P03. **Exit:** Private encrypted journal. **Status:** PENDING.

| Task ID | Work | Original prerequisites | Additional sequencing | Acceptance evidence | Status | Priority |
| --- | --- | --- | --- | --- | --- | --- |
| LOS-F04-01 | Local entries. | P01, P02, P03 | Phase prerequisites | Create/edit/delete encrypted local entry, reopen after restart | PENDING | P1 |
| LOS-F04-02 | rich text. | P01, P02, P03 | Phase prerequisites | Rich text serialized and rendered safely, no executable markup | PENDING | P1 |
| LOS-F04-03 | photos. | P01, P02, P03 | Phase prerequisites | Import photo encrypted; remove original grant and temporary plaintext | PENDING | P1 |
| LOS-F04-04 | voice recording. | P01, P02, P03 | Phase prerequisites | Record only after microphone permission; cancel/revoke leaves no exposed bytes | PENDING | P1 |
| LOS-F04-05 | mood selection. | P01, P02, P03 | Phase prerequisites | Select mood and edit; encrypted persisted value | PENDING | P1 |
| LOS-F04-06 | emotion/activity tags. | P01, P02, P03 | Phase prerequisites | Manage emotion/activity tags without leaking into logs | PENDING | P1 |
| LOS-F04-07 | prompts. | P01, P02, P03 | Phase prerequisites | Offline prompts load with opt-out | PENDING | P1 |
| LOS-F04-08 | gratitude. | P01, P02, P03 | Phase prerequisites | Gratitude entry saved and privately displayed | PENDING | P1 |
| LOS-F04-09 | search/calendar. | P01, P02, P03 | Phase prerequisites | Search/calendar only when unlocked; lock clears results | PENDING | P1 |
| LOS-F04-10 | private lock. | P01, P02, P03 | Phase prerequisites | Auth/auto-lock and deep-link bypass tests pass | PENDING | P1 |
| LOS-F04-11 | trends. | P01, P02, P03 | Phase prerequisites | Descriptive trends computed on actual entries, no diagnosis | PENDING | P1 |
| LOS-F04-12 | on-this-day. | P01, P02, P03 | Phase prerequisites | On-this-day uses historical date and private guard | PENDING | P1 |
| LOS-F04-13 | PDF/text export. | P01, P02, P03 | Phase prerequisites | Preview export, explicit destination; no residual temporary file | PENDING | P1 |
| LOS-F04-14 | reminders. | P01, P02, P03 | P04 scheduler | Opt-in generic reminders avoid entry content | PENDING | P1 |

Sensitive data path may not be enabled until applicable authentication, encryption, recovery and platform tests are accepted. Synthetic fixture-only work may proceed within authorized scope.

## LOS-P08 — Finance

**Entry:** P01, P02, P03. **Exit:** Exact financial arithmetic. **Status:** PENDING.

| Task ID | Work | Original prerequisites | Additional sequencing | Acceptance evidence | Status | Priority |
| --- | --- | --- | --- | --- | --- | --- |
| LOS-F05-01 | Income/expense. | P01, P02, P03 | Phase prerequisites | Income/expense exact minor units; validate invalid and overflow inputs | PENDING | P1 |
| LOS-F05-02 | categories. | P01, P02, P03 | Phase prerequisites | Assign category and update historical reporting consistently | PENDING | P1 |
| LOS-F05-03 | cash/bank/wallet accounts. | P01, P02, P03 | Phase prerequisites | Create accounts; balance opening amount + ledger by currency | PENDING | P1 |
| LOS-F05-04 | budgets. | P01, P02, P03 | Phase prerequisites | Budget period/category limits compare same-currency spending | PENDING | P1 |
| LOS-F05-05 | recurring expenses. | P01, P02, P03 | Phase prerequisites | Recurring instance dedup by origin/occurrence key | PENDING | P1 |
| LOS-F05-06 | subscription tracking. | P01, P02, P03 | Phase prerequisites | Subscription next date and cost match recurring record | PENDING | P1 |
| LOS-F05-07 | bills. | P01, P02, P03 | Phase prerequisites | Bill status and due reminders persist without duplicate | PENDING | P1 |
| LOS-F05-08 | savings. | P01, P02, P03 | Phase prerequisites | Savings total derived from actual designated entries | PENDING | P1 |
| LOS-F05-09 | transfers. | P01, P02, P03 | Phase prerequisites | Atomic transfer references both accounts; excluded from income/expense | PENDING | P1 |
| LOS-F05-10 | receipts. | P01, P02, P03 | Phase prerequisites | Encrypted receipt lifecycle and authorized preview | PENDING | P1 |
| LOS-F05-11 | charts. | P01, P02, P03 | Phase prerequisites | Charts reconcile with ledger and accessible totals | PENDING | P1 |
| LOS-F05-12 | CSV/PDF. | P01, P02, P03 | Phase prerequisites | CSV/PDF user preview, exact amounts, escape CSV injection | PENDING | P1 |
| LOS-F05-13 | currencies. | P01, P02, P03 | Phase prerequisites | Currency precision validated; mixed currencies never silently summed | PENDING | P1 |
| LOS-F05-14 | budget alerts. | P01, P02, P03 | Phase prerequisites | Alert once per threshold/period, opt-in | PENDING | P1 |
| LOS-F05-15 | comparisons. | P01, P02, P03 | Phase prerequisites | Period comparisons same currency and explicit date windows | PENDING | P1 |

Sensitive data path may not be enabled until applicable authentication, encryption, recovery and platform tests are accepted. Synthetic fixture-only work may proceed within authorized scope.

## LOS-P09 — Goals/events

**Entry:** P04, P05, P08. **Exit:** Linked progress and annual reminders. **Status:** PENDING.

| Task ID | Work | Original prerequisites | Additional sequencing | Acceptance evidence | Status | Priority |
| --- | --- | --- | --- | --- | --- | --- |
| LOS-F06-01 | Short/long-term goals. | P04, P05, P08 | Phase prerequisites | Create short/long goals with stable ID | PENDING | P1 |
| LOS-F06-02 | categories. | P04, P05, P08 | Phase prerequisites | Category assignment and filters persist | PENDING | P1 |
| LOS-F06-03 | deadlines. | P04, P05, P08 | Phase prerequisites | Deadline/date validation and elapsed state | PENDING | P1 |
| LOS-F06-04 | milestones. | P04, P05, P08 | Phase prerequisites | Milestone CRUD and progress recompute | PENDING | P1 |
| LOS-F06-05 | numeric progress. | P04, P05, P08 | Phase prerequisites | Numeric unit and range validation; history retained | PENDING | P1 |
| LOS-F06-06 | linked tasks/habits. | P04, P05, P08 | Phase prerequisites | Link task/habit by stable event ID; retries not double counted | PENDING | P1 |
| LOS-F06-07 | savings goals. | P04, P05, P08 | P08 | Savings progress matches same-currency verified finance records | PENDING | P1 |
| LOS-F06-08 | vision board. | P04, P05, P08 | Phase prerequisites | Vision board assets stored privately, explicit removal | PENDING | P1 |
| LOS-F06-09 | reminders. | P04, P05, P08 | P04 scheduler | Opt-in goal reminders cancel when archived | PENDING | P1 |
| LOS-F06-10 | celebrations. | P04, P05, P08 | Phase prerequisites | Celebration triggered once by actual milestone | PENDING | P1 |
| LOS-F06-11 | reflection. | P04, P05, P08 | Phase prerequisites | Reflection persisted privately, no ad/log exposure | PENDING | P1 |
| LOS-F06-12 | archive. | P04, P05, P08 | Phase prerequisites | Archive retains historical logs and removes active view | PENDING | P1 |
| LOS-F07-01 | Birthdays. | P04, P05, P08 | Phase prerequisites | Create birthday and display correct next date | PENDING | P1 |
| LOS-F07-02 | anniversaries. | P04, P05, P08 | Phase prerequisites | Anniversary repeats with year-aware age/count | PENDING | P1 |
| LOS-F07-03 | custom events. | P04, P05, P08 | Phase prerequisites | Custom dated event persists and sorts | PENDING | P1 |
| LOS-F07-04 | annual recurrence. | P04, P05, P08 | Phase prerequisites | Feb 29 policy Feb 28 or Mar 1 explicit and tested | PENDING | P1 |
| LOS-F07-05 | optional contact import. | P04, P05, P08 | Phase prerequisites | Contacts permission opt-in; refusal/revocation leaves manual entry | PENDING | P2 |
| LOS-F07-06 | countdowns. | P04, P05, P08 | Phase prerequisites | Countdown handles timezone/date changes | PENDING | P1 |
| LOS-F07-07 | advance reminders. | P04, P05, P08 | P04 scheduler | Advance reminder scheduled once, restored on reboot | PENDING | P1 |
| LOS-F07-08 | gifts. | P04, P05, P08 | Phase prerequisites | Gift list CRUD associated to event | PENDING | P1 |
| LOS-F07-09 | notes. | P04, P05, P08 | Phase prerequisites | Private note stored and excluded from reminders | PENDING | P1 |
| LOS-F07-10 | dashboard. | P04, P05, P08 | P06 core | Dashboard read port returns correct next event; depends P06 | PENDING | P1 |
| LOS-F07-11 | greeting templates. | P04, P05, P08 | Phase prerequisites | Offline greeting templates editable before share | PENDING | P1 |
| LOS-F07-12 | share sheet. | P04, P05, P08 | Phase prerequisites | Share sheet only after confirming selected fields | PENDING | P1 |

## LOS-P10 — Vault

**Entry:** P01, P02, P03. **Exit:** Verified secure file lifecycle. **Status:** PENDING.

| Task ID | Work | Original prerequisites | Additional sequencing | Acceptance evidence | Status | Priority |
| --- | --- | --- | --- | --- | --- | --- |
| P10-01 | Threat model and file format review | P01, P02, P03 | Phase prerequisites | Review file format, key lifecycle, threat model and secure deletion before enablement | PENDING | P1 |
| P10-02 | Verify key invalidation and recovery behavior | P01, P02, P03 | Phase prerequisites | Actual Keystore invalidation, loss, cold restart, recovery and missing key fail closed | PENDING | P1 |
| P10-03 | Test temporary sharing cleanup and recents protection | P01, P02, P03 | Phase prerequisites | Native temporary sharing cleanup, recents, screenshot and expiration tests | PENDING | P1 |
| LOS-F08-01 | PDF/image import. | P01, P02, P03 | Phase prerequisites | Select PDF/image through SAF; validate type and bounds; encrypted file | PENDING | P1 |
| LOS-F08-02 | categories. | P01, P02, P03 | Phase prerequisites | Assign category privately, locked search excludes metadata | PENDING | P1 |
| LOS-F08-03 | encryption. | P01, P02, P03 | Phase prerequisites | AEAD encrypt/decrypt only authenticated bytes; tampered bytes rejected | PENDING | P1 |
| LOS-F08-04 | PIN/biometrics. | P01, P02, P03 | Phase prerequisites | Mandatory vault auth with supported PIN/biometric recovery; reject bypass | PENDING | P1 |
| LOS-F08-05 | auto-lock. | P01, P02, P03 | Phase prerequisites | Idle/background auto-lock clears decrypted views | PENDING | P1 |
| LOS-F08-06 | expiry alerts. | P01, P02, P03 | P04 scheduler | Generic expiry reminder only on opt-in | PENDING | P1 |
| LOS-F08-07 | camera capture. | P01, P02, P03 | Phase prerequisites | Camera permission just-in-time, temporary files cleaned | PENDING | P1 |
| LOS-F08-08 | secure preview. | P01, P02, P03 | Phase prerequisites | Secure preview and recents blank/redacted on actual Android | PENDING | P1 |
| LOS-F08-09 | metadata search. | P01, P02, P03 | Phase prerequisites | Search metadata only after valid session; lock clears cached results | PENDING | P1 |
| LOS-F08-10 | encrypted backup. | P01, P02, P03; integration P16 | P16 (full recovery; P10 base secure lifecycle earlier) | Cross-device authenticated restore tested; depends P16 | PENDING | P1 |
| LOS-F08-11 | explicit sharing. | P01, P02, P03 | Phase prerequisites | Explicit scoped grant with expiry/revoke and cleanup | PENDING | P1 |
| LOS-F08-12 | screenshot protection. | P01, P02, P03 | Phase prerequisites | Verify actual screenshot/recents policy on supported Android | PENDING | P1 |
| LOS-F08-13 | offline scan/crop. | P01, P02, P03 | Phase prerequisites | Offline scan/crop produces encrypted final asset, no plaintext residue | PENDING | P1 |
| LOS-F08-14 | deletion. | P01, P02, P03 | Phase prerequisites | Confirm delete; recover interrupted cleanup without orphan plaintext | PENDING | P1 |

Sensitive data path may not be enabled until applicable authentication, encryption, recovery and platform tests are accepted. Synthetic fixture-only work may proceed within authorized scope.

## LOS-P11 — Water/sleep

**Entry:** P01, P02, P03. **Exit:** Accurate local logs. **Status:** PENDING.

| Task ID | Work | Original prerequisites | Additional sequencing | Acceptance evidence | Status | Priority |
| --- | --- | --- | --- | --- | --- | --- |
| LOS-F09-01 | Custom goal. | P01, P02, P03 | Phase prerequisites | User-defined positive goal persists; no prescriptive health target | PENDING | P1 |
| LOS-F09-02 | quick amounts. | P01, P02, P03 | Phase prerequisites | Quick amounts write once per action; unit validation | PENDING | P1 |
| LOS-F09-03 | bottle sizes. | P01, P02, P03 | Phase prerequisites | Bottle presets edited and retained | PENDING | P1 |
| LOS-F09-04 | ml/litre. | P01, P02, P03 | Phase prerequisites | ml/litre display conversion round-trip exact | PENDING | P1 |
| LOS-F09-05 | reminders. | P01, P02, P03 | P04 scheduler | Opt-in reminders and quiet hours | PENDING | P1 |
| LOS-F09-06 | history. | P01, P02, P03 | Phase prerequisites | Local-date history matches integer ml records | PENDING | P1 |
| LOS-F09-07 | trends. | P01, P02, P03 | Phase prerequisites | Trend periods reflect actual logs | PENDING | P1 |
| LOS-F09-08 | edit/undo. | P01, P02, P03 | Phase prerequisites | Edit/undo idempotent; total recalculated | PENDING | P1 |
| LOS-F09-09 | widget. | P01, P02, P03; integration P14 | P14 | Native water action same repository and dedup; depends P14 | PENDING | P1 |
| LOS-F09-10 | quiet hours. | P01, P02, P03 | Phase prerequisites | Quiet hours crossing midnight suppress reminders | PENDING | P1 |
| LOS-F10-01 | Manual bedtime/wake time. | P01, P02, P03 | Phase prerequisites | Manual instants validate end after start; retain timezone metadata | PENDING | P1 |
| LOS-F10-02 | duration. | P01, P02, P03 | Phase prerequisites | Cross-midnight/DST duration uses actual elapsed time | PENDING | P1 |
| LOS-F10-03 | subjective quality. | P01, P02, P03 | Phase prerequisites | Subjective quality optional; no medical claim | PENDING | P1 |
| LOS-F10-04 | goals. | P01, P02, P03 | Phase prerequisites | User-defined sleep goal persists | PENDING | P1 |
| LOS-F10-05 | reminders. | P01, P02, P03 | P04 scheduler | Opt-in reminder handles timezone and cancellation | PENDING | P1 |
| LOS-F10-06 | history. | P01, P02, P03 | Phase prerequisites | History uses recorded local date and timezone | PENDING | P1 |
| LOS-F10-07 | trends. | P01, P02, P03 | Phase prerequisites | Trend derived from existing samples; missing data distinct | PENDING | P1 |
| LOS-F10-08 | naps. | P01, P02, P03 | Phase prerequisites | Nap recorded separately, no double counts | PENDING | P1 |
| LOS-F10-09 | notes. | P01, P02, P03 | Phase prerequisites | Encrypted notes persist and clear when locked | PENDING | P1 |
| LOS-F10-10 | optional Health Connect. | P01, P02, P03 | Phase prerequisites | Optional Health Connect permission and import dedup; revoked stays local | PENDING | P2 |
| LOS-F10-11 | consistency. | P01, P02, P03 | Phase prerequisites | Consistency measure documented, verified with date fixture | PENDING | P1 |
| LOS-F10-12 | widget. | P01, P02, P03; integration P14 | P14 | Widget privacy and refresh tested; depends P14 | PENDING | P1 |

Sensitive data path may not be enabled until applicable authentication, encryption, recovery and platform tests are accepted. Synthetic fixture-only work may proceed within authorized scope.

## LOS-P12 — Life score

**Entry:** P06, P07, P08, P09, P11. **Exit:** Explainable score with coverage. **Status:** PENDING.

| Task ID | Work | Original prerequisites | Additional sequencing | Acceptance evidence | Status | Priority |
| --- | --- | --- | --- | --- | --- | --- |
| LOS-F11-01 | Weighted calculation. | P06, P07, P08, P09, P11 | Phase prerequisites | Weighted mean over applicable recorded values; bounded, coverage; no data unavailable | PENDING | P1 |
| LOS-F11-02 | reactive updates. | P06, P07, P08, P09, P11 | Phase prerequisites | Update after committed source mutation | PENDING | P1 |
| LOS-F11-03 | history. | P06, P07, P08, P09, P11 | Phase prerequisites | Date/versioned snapshots preserve past weights | PENDING | P1 |
| LOS-F11-04 | averages. | P06, P07, P08, P09, P11 | Phase prerequisites | Averages exclude unavailable days and show sample count | PENDING | P1 |
| LOS-F11-05 | breakdown. | P06, P07, P08, P09, P11 | Phase prerequisites | Breakdown sums to displayed score and explains coverage | PENDING | P1 |
| LOS-F11-06 | preferences. | P06, P07, P08, P09, P11 | Phase prerequisites | Change weights with validation/versioning, no history rewrite | PENDING | P1 |
| LOS-F11-07 | disabled-module exclusion. | P06, P07, P08, P09, P11 | Phase prerequisites | Disabled module excluded from numerator and denominator | PENDING | P1 |
| LOS-F11-08 | snapshots. | P06, P07, P08, P09, P11 | Phase prerequisites | Snapshot unique per date/version, deterministic replay | PENDING | P1 |
| LOS-F11-09 | suggestions. | P06, P07, P08, P09, P11 | Phase prerequisites | Suggestions tied to recorded data and never moralize | PENDING | P1 |
| LOS-F11-10 | progress cards. | P06, P07, P08, P09, P11 | Phase prerequisites | Progress cards show real source score and missing states | PENDING | P1 |

## LOS-P13 — Insights

**Entry:** P07, P08, P09, P11, P12. **Exit:** Local explainable rules. **Status:** PENDING.

| Task ID | Work | Original prerequisites | Additional sequencing | Acceptance evidence | Status | Priority |
| --- | --- | --- | --- | --- | --- | --- |
| LOS-F14-01 | Local rules. | P07, P08, P09, P11, P12 | Phase prerequisites | Deterministic local rule versions tested against fixture | PENDING | P1 |
| LOS-F14-02 | period comparisons. | P07, P08, P09, P11, P12 | Phase prerequisites | Compare like periods with ranges and sample sizes | PENDING | P1 |
| LOS-F14-03 | habits. | P07, P08, P09, P11, P12 | Phase prerequisites | Habit insight derived from actual scheduled completion | PENDING | P1 |
| LOS-F14-04 | spending. | P07, P08, P09, P11, P12 | Phase prerequisites | Spending rule respects currency and exact totals | PENDING | P1 |
| LOS-F14-05 | sleep. | P07, P08, P09, P11, P12 | Phase prerequisites | Sleep insight descriptive, no medical diagnosis | PENDING | P1 |
| LOS-F14-06 | goals. | P07, P08, P09, P11, P12 | Phase prerequisites | Goal insight based on dedup progress | PENDING | P1 |
| LOS-F14-07 | mood. | P07, P08, P09, P11, P12 | Phase prerequisites | Mood insight descriptive, never causal or diagnostic | PENDING | P1 |
| LOS-F14-08 | cross-module patterns. | P07, P08, P09, P11, P12 | Phase prerequisites | Cross-module pattern uses paired eligible samples; no causal assertion | PENDING | P1 |
| LOS-F14-09 | suggestions. | P07, P08, P09, P11, P12 | Phase prerequisites | Suggested action explains rule and can be dismissed | PENDING | P1 |
| LOS-F14-10 | explanations. | P07, P08, P09, P11, P12 | Phase prerequisites | Show formula/rule, range, qualifying sample count | PENDING | P1 |
| LOS-F14-11 | minimum samples. | P07, P08, P09, P11, P12 | Phase prerequisites | Missing or sub-threshold sample suppresses insight | PENDING | P1 |
| LOS-F14-12 | dismiss/preferences. | P07, P08, P09, P11, P12 | Phase prerequisites | Dismiss/preferences persist; disabling source removes eligible results | PENDING | P1 |

## LOS-P14 — Widgets

**Entry:** P06, P09, P11, P12. **Exit:** Native widget consistency. **Status:** PENDING.

| Task ID | Work | Original prerequisites | Additional sequencing | Acceptance evidence | Status | Priority |
| --- | --- | --- | --- | --- | --- | --- |
| LOS-F12-01 | Score. | P06, P09, P11, P12 | Phase prerequisites | Score snapshot shows coverage and unavailable state | PENDING | P1 |
| LOS-F12-02 | tasks. | P06, P09, P11, P12 | Phase prerequisites | Task list/action uses committed source and stable request ID | PENDING | P1 |
| LOS-F12-03 | habits. | P06, P09, P11, P12 | Phase prerequisites | Habit action dedup after process death | PENDING | P1 |
| LOS-F12-04 | water quick add. | P06, P09, P11, P12 | Phase prerequisites | Water quick add idempotent and privacy-safe | PENDING | P1 |
| LOS-F12-05 | expenses. | P06, P09, P11, P12 | Phase prerequisites | Finance widget hides details by default; explicit enable only | PENDING | P1 |
| LOS-F12-06 | events. | P06, P09, P11, P12 | Phase prerequisites | Events widget previews generic upcoming counts by default | PENDING | P1 |
| LOS-F12-07 | goals. | P06, P09, P11, P12 | Phase prerequisites | Goal progress from authorized snapshot | PENDING | P1 |
| LOS-F12-08 | shortcuts. | P06, P09, P11, P12 | Phase prerequisites | Shortcuts respect lock and route validation | PENDING | P1 |
| LOS-F12-09 | themes. | P06, P09, P11, P12 | Phase prerequisites | Theme changes refresh without leaking content | PENDING | P1 |
| LOS-F12-10 | sizes. | P06, P09, P11, P12 | Phase prerequisites | Resize supported widgets on launcher; responsive readable layout | PENDING | P1 |
| LOS-F12-11 | refresh. | P06, P09, P11, P12 | Phase prerequisites | Refresh after writes/restart; stale indication if unavailable | PENDING | P1 |
| LOS-F12-12 | privacy mode. | P06, P09, P11, P12 | Phase prerequisites | Locked device and opt-out show no private data | PENDING | P1 |

## LOS-P15 — Recap

**Entry:** P07, P08, P09, P11, P12, P13. **Exit:** Real statistics and private sharing. **Status:** PENDING.

| Task ID | Work | Original prerequisites | Additional sequencing | Acceptance evidence | Status | Priority |
| --- | --- | --- | --- | --- | --- | --- |
| LOS-F13-01 | Yearly/monthly/quarterly recap. | P07, P08, P09, P11, P12, P13 | Phase prerequisites | Generate quarter/month/year periods with fixed boundary | PENDING | P1 |
| LOS-F13-02 | task totals. | P07, P08, P09, P11, P12, P13 | Phase prerequisites | Task totals reconcile with occurrence logs | PENDING | P1 |
| LOS-F13-03 | streaks. | P07, P08, P09, P11, P12, P13 | Phase prerequisites | Streak results match schedule versions | PENDING | P1 |
| LOS-F13-04 | goals. | P07, P08, P09, P11, P12, P13 | Phase prerequisites | Goal totals match dedup logs | PENDING | P1 |
| LOS-F13-05 | finance. | P07, P08, P09, P11, P12, P13 | Phase prerequisites | Finance period separated by currency and privacy toggle | PENDING | P1 |
| LOS-F13-06 | mood. | P07, P08, P09, P11, P12, P13 | Phase prerequisites | Mood data descriptive; insufficient data suppressed | PENDING | P1 |
| LOS-F13-07 | wellness. | P07, P08, P09, P11, P12, P13 | Phase prerequisites | Water/sleep correct units and date range | PENDING | P1 |
| LOS-F13-08 | milestones. | P07, P08, P09, P11, P12, P13 | Phase prerequisites | Milestones real and unique | PENDING | P1 |
| LOS-F13-09 | animated stories. | P07, P08, P09, P11, P12, P13 | Phase prerequisites | Animated story works with reduced-motion setting | PENDING | P1 |
| LOS-F13-10 | share cards. | P07, P08, P09, P11, P12, P13 | Phase prerequisites | Share preview selected fields only | PENDING | P1 |
| LOS-F13-11 | PDF. | P07, P08, P09, P11, P12, P13 | Phase prerequisites | PDF content equals approved preview, private temp cleanup | PENDING | P1 |
| LOS-F13-12 | privacy filters. | P07, P08, P09, P11, P12, P13 | Phase prerequisites | Default excludes sensitive fields; opt-in per export | PENDING | P1 |
| LOS-F13-13 | archive. | P07, P08, P09, P11, P12, P13 | Phase prerequisites | Versioned snapshot archive can reopen/delete | PENDING | P1 |

## LOS-P16 — Backup/export

**Entry:** P07, P08, P09, P10, P11, P12, P13, P15. **Exit:** Portable encrypted recovery. **Status:** PENDING.

| Task ID | Work | Original prerequisites | Additional sequencing | Acceptance evidence | Status | Priority |
| --- | --- | --- | --- | --- | --- | --- |
| P16-01 | Implement authenticated backup manifest and password KDF | P07, P08, P09, P10, P11, P12, P13, P15 | Phase prerequisites | Finalize canonical manifest/KDF/nonce schedule, maintained crypto libraries, authenticated test vectors | PENDING | P1 |
| P16-02 | Stage restore with schema validation and atomic replacement | P07, P08, P09, P10, P11, P12, P13, P15 | P16-01 | Restore into new encrypted generation; validate all data; atomic journal and recovery | PENDING | P1 |
| P16-03 | Test corruption wrong password interruption and low storage | P07, P08, P09, P10, P11, P12, P13, P15 | P16-01/02 | Wrong password, corruption, truncation, killed process and low disk preserve original | PENDING | P1 |
| P16-04 | Implement free data export and complete deletion | P07, P08, P09, P10, P11, P12, P13, P15 | Phase prerequisites | Free export and deletion verified per record class, explicit preview; cleanup and logs | PENDING | P1 |

MVP recovery slice may be scoped earlier using the same reviewed security contracts; full P16 remains pending until all source domains are supported and interruption tests pass.

## LOS-P17 — Monetization

**Entry:** P03, P06. **Exit:** Isolated ads and billing. **Status:** PENDING.

| Task ID | Work | Original prerequisites | Additional sequencing | Acceptance evidence | Status | Priority |
| --- | --- | --- | --- | --- | --- | --- |
| P17-01 | Configure test ad IDs and consent | P03, P06 | Phase prerequisites | Test IDs only until release approval; consent states and no-init exclusions tested | PENDING | P1 |
| P17-02 | Implement placement exclusions and frequency caps | P03, P06 | Phase prerequisites | Whitelist safe placements, caps persisted; sensitive/excluded routes never load ads | PENDING | P1 |
| P17-03 | Implement Play Billing purchase acknowledgement and restore | P03, P06 | Phase prerequisites | Test purchase, acknowledgement, restore, duplicate callbacks and no entitlement from pending | PENDING | P1 |
| P17-04 | Reconcile offline entitlement and expiry | P03, P06 | Phase prerequisites | Reconcile cached verified-as-possible entitlement with expiry/revocation; no data lock | PENDING | P1 |
| P17-05 | Test canceled pending refunded and unavailable purchases | P03, P06 | P17-03/04 | Test canceled, pending, refunded and unavailable purchase flows | PENDING | P1 |
| P17-06 | Document backend-free fraud limitations | P03, P06 | Phase prerequisites | Review documented fraud limits with owner; no server claims | PENDING | P1 |

## LOS-P18 — Accessibility/localization

**Entry:** P02, P03, P04, P05, P06, P07, P08, P09, P10, P11, P12, P13, P14, P15, P16, P17. **Exit:** English/Hindi and accessible screens. **Status:** PENDING.

| Task ID | Work | Original prerequisites | Additional sequencing | Acceptance evidence | Status | Priority |
| --- | --- | --- | --- | --- | --- | --- |
| P18-01 | Translate English and Hindi resources | P02, P03, P04, P05, P06, P07, P08, P09, P10, P11, P12, P13, P14, P15, P16, P17 | Phase prerequisites | All ARB keys resolved in English/Hindi incl dates, currency, plural and errors | PENDING | P1 |
| P18-02 | Audit all screens with TalkBack and large text | P02, P03, P04, P05, P06, P07, P08, P09, P10, P11, P12, P13, P14, P15, P16, P17 | Phase prerequisites | TalkBack order and descriptions, 200% text and controls; no clipping | PENDING | P1 |
| P18-03 | Test tablet and small screen layouts | P02, P03, P04, P05, P06, P07, P08, P09, P10, P11, P12, P13, P14, P15, P16, P17 | Phase prerequisites | Verify phone/tablet, portrait/landscape and keyboard | PENDING | P1 |

## LOS-P19 — Security/performance

**Entry:** P16, P17, P18. **Exit:** Security and benchmark evidence. **Status:** PENDING.

| Task ID | Work | Original prerequisites | Additional sequencing | Acceptance evidence | Status | Priority |
| --- | --- | --- | --- | --- | --- | --- |
| P19-01 | Audit private data flows and SDK isolation | P16, P17, P18 | Phase prerequisites | Review data-flow inventory including SDK network and redacted logs | PENDING | P0 |
| P19-02 | Verify encryption and backup exclusions | P16, P17, P18 | Phase prerequisites | Run native crypto, lost key, tamper and packaged backup exclusions | PENDING | P0 |
| P19-03 | Benchmark startup memory frames and download size | P16, P17, P18 | Phase prerequisites | Collect release-profile device startup/frame/RSS/size benchmarks | PENDING | P0 |
| P19-04 | Stress test 100000 transactions and 10000 tasks | P16, P17, P18 | Phase prerequisites | 100k finance and 10k task fixture correctness/query responsiveness | PENDING | P0 |
| P19-05 | Resolve critical and high security defects | P16, P17, P18 | Phase prerequisites | No unresolved critical/high security findings; independent retest | PENDING | P0 |

## LOS-P20 — Regression

**Entry:** P19. **Exit:** All QA gates passed. **Status:** PENDING.

| Task ID | Work | Original prerequisites | Additional sequencing | Acceptance evidence | Status | Priority |
| --- | --- | --- | --- | --- | --- | --- |
| P20-01 | Execute all QA gates below | P19 | Phase prerequisites | All QA-01–28 pass at candidate commit or explicitly documented invalid optional scope | PENDING | P0 |
| P20-02 | Resolve regressions and rerun impacted tests | P19 | Phase prerequisites | Fix each regression and rerun affected plus full suite | PENDING | P0 |
| P20-03 | Record physical device evidence and release candidate commit | P19 | Phase prerequisites | Record physical devices, commands, logs and exact candidate SHA | PENDING | P0 |

## LOS-P21 — Release preparation

**Entry:** P20. **Exit:** Signed AAB and store checklist; publication separate. **Status:** PENDING.

| Task ID | Work | Original prerequisites | Additional sequencing | Acceptance evidence | Status | Priority |
| --- | --- | --- | --- | --- | --- | --- |
| P21-01 | Configure secure release signing outside repository | P20 | Phase prerequisites | Owner creates upload key outside repo; verify secrets excluded | PENDING | P0 |
| P21-02 | Build and verify signed AAB locally | P20 | P21-01 | Build signed local AAB, inspect signature/manifest/ABI and install equivalent signed APK | PENDING | P0 |
| P21-03 | Prepare icon screenshots feature graphic and listing | P20 | Phase prerequisites | Actual app captures, adaptive icon/splash, store artwork and truthful text | PENDING | P0 |
| P21-04 | Prepare privacy policy terms and Data Safety | P20 | Phase prerequisites | Privacy/terms/Data Safety reflect actual data flows and SDK behavior | PENDING | P0 |
| P21-05 | Verify current Play target API billing ads and consent rules | P20 | Phase prerequisites | Review current official Play API, billing, ads, consent and account eligibility | PENDING | P0 |
| P21-06 | Obtain explicit publication authorization | P20 | P21-02/03/04/05 + owner | Explicit owner authorization; publishing is separate action | PENDING | P0 |
