# LifeOS QA execution tracker

Planning snapshot: 17 December 2026 (IST) | Branch: `development/lifeos-foundation` | [Source commit](https://github.com/gauravprajapat-23/LifeOS/commit/c1c0148880dbfa04cd55a87febd7ea9bd7ebbd2e).

The original TEST_PLAN.md defines the test strategy. This register transcribes and operationalizes its 28 acceptance cases. Complete evidence for exact candidate SHA, runner/device, steps, expected/actual and result. All PENDING today; partial host checks below do not satisfy release QA. Test on synthetic data only. QA-26 signed AAB final check occurs during P21; P20 may verify the candidate regression and preliminary release configuration, with final QA-26 still pending until actual signed artifact. Do not mark overall release gate complete early.

| QA ID | Scenario | Dependencies | Steps and expected result | Evidence runner | Actual | Status |
| --- | --- | --- | --- | --- | --- | --- |
| QA-01 | Onboarding | P03/P04/P05 | Fresh launch with internet absent. Skip optional setup/notifications; choose modules and preferences; create first task/habit. Restart and verify persisted preferences/activity; repeated resume must not duplicate it. | Physical device + local test harness | Not run for full gate | PENDING |
| QA-02 | Restart/process death | All persistence + P01 | Save records, kill process during committed and uncommitted writes, relaunch/reboot. Committed records survive; interrupted work is recovered/rolled back; no inconsistent counts. | Physical device + local test harness | Not run for full gate | PENDING |
| QA-03 | Airplane mode | Core workflows | Enable airplane mode at startup and during use; create/edit/read/search/filter valid records in available modules; core UI remains usable; paid/network actions explain failure without blocking. | Physical device + local test harness | Not run for full gate | PENDING |
| QA-04 | Recurrence | P04/P08/P09 | Generate repeated task occurrences with repeated scheduler calls, monthly boundaries, skipped leap day, edits and duplicate creation; deterministic unique occurrences and unchanged historical records; events use selected Feb 28/Mar 1 policy. | Physical device + local test harness | Not run for full gate | PENDING |
| QA-05 | Notifications | P04 + source modules | Grant/deny/revoke permissions, create/snooze/reschedule/cancel, reboot, change zone/clock and enter quiet hours. No duplicate or obsolete notifications; denied state has fallback. Verify real OS delivery where expected, not just database records. | Physical device + local test harness | Not run for full gate | PENDING |
| QA-06 | Streaks | P05 | Binary/numeric positive and reduction habits with rest days, pause/archive and schedule edits. Test current and longest streak against fixture calendar; history uses original schedule; achievements are idempotent. | Deterministic unit/DB fixtures + device UI | Not run for full gate | PENDING |
| QA-07 | Finance | P08 | Verify exact integer minor units, independent currency totals, recurrence, overdraft/category policy, budgets, account transfers and duplicate reversal. Transfer decreases one account/increases another but never counts in income/expense. Reconcile CSV/PDF values to stored records. | Deterministic unit/DB fixtures + device UI | Not run for full gate | PENDING |
| QA-08 | Diary encryption | P07/P19 | Save synthetic text/photos/audio, close/lock/reopen, inspect storage/logs/ad payloads while locked, corrupt ciphertext and test invalidated key. No plaintext content leaks; tamper fails safely; locked search/preview redacted; exports only after explicit authorization. | Physical device + local test harness | Not run for full gate | PENDING |
| QA-09 | Vault security | P10/P19 | Import PDF/image, preview, search, camera/crop, background/timeout, lock/re-auth, share and expire temporary files, delete. Tampered data must not decrypt; screenshot/recents must be protected where supported; no ads; no stale temporary files. Device integration required. | Physical device + local test harness | Not run for full gate | PENDING |
| QA-10 | Goals | P09 | Create targets/milestones, link task/habit and log numeric progress; rerun same action, modify source log, archive. Progress accurately derived and not double-counted, reminders and countdowns consistent. | Physical device + local test harness | Not run for full gate | PENDING |
| QA-11 | Wellness | P11 | Log and edit/undo water with explicit user goal and units; verify exact sums. Test sleep across midnight, DST, zone changes, naps and invalid end/start. Optional permissions denied still allow manual logging. No medical recommendations or fabricated sleep data. | Physical device + local test harness | Not run for full gate | PENDING |
| QA-12 | Life score | P12 | Known sample task 80/habit 60 with all other components unrecorded gives weighted mean 70, coverage 50% if all enabled/applicable; disabling habits recalculates over tasks alone (80). Include explicit incomplete value 0 vs missing/null, all missing (unavailable), 0/100 bounds and versioned snapshots. Test reactive updates and coverage denominator definition. | Deterministic unit/DB fixtures + device UI | Not run for full gate | PENDING |
| QA-13 | Insights | P13 | Empty, too-small, sufficient and changed sample windows; exact denominators/ranges, comparison values and dismiss preferences. Suppress insufficient evidence and avoid unsupported causation. | Deterministic unit/DB fixtures + device UI | Not run for full gate | PENDING |
| QA-14 | Widgets | P14 | Create multiple native widget instances, privacy default, update/edit source records, process/reboot, tap duplicate action quickly, change themes/sizes. Values consistent with app, writes idempotent and sensitive content hidden by default. Launcher testing mandatory. | Physical device + local test harness | Not run for full gate | PENDING |
| QA-15 | Recap | P15 | Quarter/month/year boundaries, empty/insufficient, edited history and multiple currencies; reconcile totals to source logs; preview approved share fields, ensure excluded fields absent in exports. | Physical device + local test harness | Not run for full gate | PENDING |
| QA-16 | Backup/restore | P16 | Export portable encrypted snapshot from synthetic source, restore into clean install, compare semantic records/attachments/constraints; incorrect password/tamper rejected before replacement; free user succeeds; no plaintext sensitive temp/backups. | Physical device + local test harness | Not run for full gate | PENDING |
| QA-17 | Interrupted restore | P16 | Inject failure before/after validation and during staging/commit; test low storage, malformed metadata, wrong password, unsupported schema, path traversal and truncated archive. Original store remains valid or complete recovery is deterministic; no partial replacement or untrusted paths. | Physical device + local test harness | Not run for full gate | PENDING |
| QA-18 | Migrations | P01/P16 | Open fixture for every supported old schema version, migrate with valid records, enforce foreign keys and constraints, reopen and compare semantic data; rollback simulated failure and retry safely. No destructive silent migration. | Physical device + local test harness | Not run for full gate | PENDING |
| QA-19 | Purchases | P17 | Test store's real licensed/test account environment: pending/cancel/decline, acknowledge eligible purchase once, restore, refund/revocation and offline cache expiry. No grant from unverified local preference; no lost core access. Backend-free limitations documented. | Physical device + local test harness | Not run for full gate | PENDING |
| QA-20 | Ad failure | P17 | Use test IDs; decline consent, simulate no-fill/network/SDK failures; ensure bounded frequency and eligible Pro suppression, no ads in sensitive/edit/restore/purchase flows, no private data in requests, core stays usable. | Physical device + local test harness | Not run for full gate | PENDING |
| QA-21 | Permission denial | P03 + integrations | Deny/revoke notifications, contacts, calendar, camera/audio, storage/file picker, optional Health Connect and other currently used permissions. Explain purpose, support fallback, no unnecessary requests or permission loops. | Physical device + local test harness | Not run for full gate | PENDING |
| QA-22 | Accessibility | P02/P18 | Both locales, TalkBack actions and order, large text, all themes and contrast, focus/keyboard, chart text equivalents and gesture alternatives. No important text clipped or invisible; no color-only meaning. | Physical device + local test harness | Not run for full gate | PENDING |
| QA-23 | Layout | P18 | Compact phone (target 320 logical px), typical phone, tablet/landscape, keyboard/open sheet/safe area and font scale. No overflow, obstructed controls, duplicate scrollbars or layout regressions. | Physical device + local test harness | Not run for full gate | PENDING |
| QA-24 | Low memory/storage | P19 | Seed stress data, simulate low memory/process eviction and storage failure on writes/import/backup, relaunch and verify original data remains usable; no unbounded list/image loading. | Physical device + local test harness | Not run for full gate | PENDING |
| QA-25 | Time zone/DST | P04/P05/P09/P11 | Repeat across midnight, local-day shifts, leap years, DST gap/overlap and travel zones. Validate intended wall-clock schedule and unambiguous persisted instants, no duplicate reminders. | Physical device + local test harness | Not run for full gate | PENDING |
| QA-26 | Release build | P21 candidate artifact (P20 preliminary gate) | Local signed AAB generated/checks pass with secure owner-controlled signing; install release-variant artifact through authorized internal route, reproduce offline regression; verify build metadata and no dev/test ad settings or secrets. No submission without authorization. | Physical device + local test harness | Not run for full gate | PENDING |
| QA-27 | Security regression | P19 | Audit permissions/backup rules/SDK data flows, file traversal, tamper, invalid keys, unauthorized screen access, logs, share expiration and stored sensitive data; retest mitigations on supported devices. No open critical/high defects. | Physical device + local test harness | Not run for full gate | PENDING |
| QA-28 | End-to-end | P20 full product | Fresh-install journey: offline onboarding, task + habit completion/dashboard refresh, goal/water/finance/diary/event interactions, optional widget, score/insights/recap, backup/restore, restart and review data; separately test monetization when network permitted. Every enabled feature must be actual functionality. | Physical device + local test harness | Not run for full gate | PENDING |

## Foundation evidence (historical, exact scope)

| Command/check | Actual result | Scope |
| --- | --- | --- |
| flutter pub get --offline --enforce-lockfile | Exit 0; 106 packages after integration_test | Lockfile only |
| dart run build_runner build | Success, 50 outputs in earlier P01; generated Drift schema | Host generation |
| dart format check | 25 files, 0 changed | Host formatting |
| flutter analyze --no-pub | No issues, exit 0 (5.3s) | Host static analysis |
| flutter test --no-pub | 32/32 pass | Host suite; native crypto channel simulated |
| python3 -m unittest discover -s tests -v | 39/39 pass | Host tooling, SQL and fixtures |
| ./gradlew help --no-daemon | BUILD SUCCESSFUL, 5 tasks | Dependency/configuration, not app compilation |
| flutter build apk --debug --no-pub | Failed at :jni:compileDebugJavaWithJavac; SDK platform 35 license | No APK |
| tools/verify_android_manifest.py | 7 synthetic cases, 2 binary resource-only fixture APKs pass | Not actual LifeOS APK |
| tools/run_android_acceptance.py --device <serial> --disposable-emulator | Preflight exits 2, no ADB device | No app install or native crypto test |

## Development-branch evidence (2026-12-19)

| Candidate | Observed | Does not establish |
| --- | --- | --- |
| `3fcc927` | Owner Windows debug APK built, installed and opened to setup/settings | Current candidate APK, packaged manifest/backup rules, disposable native integration or restart/key-loss |
| `4bd075d` | Flutter 3.47.4 strict analysis clean and 40 host Flutter tests passed | Android acceptance for the newer public Home flow |
| `e795411` | 41 Python host checks passed, including read-only emulator preflight and retained app-data rejection | Actual emulator preflight success, APK install or native result |

The historical failure above is not a failure of the owner's later Windows APK. The [P01B runbook](P01B_ANDROID_ACCEPTANCE.md) tracks what still needs an exact candidate. All 28 release QA scenarios remain pending.

## Test evidence record (fill per run)

| QA/task | Candidate SHA | Device model/API/build variant | Preconditions and synthetic fixture version | Commands/steps | Expected | Actual/log link | Result | Tester/date | Defect ID |
|---|---|---|---|---|---|---|---|---|---|
| — | — | — | — | — | — | — | NOT RUN | — | — |

Original evidence: [P01 verification](https://github.com/gauravprajapat-23/LifeOS/blob/c1c0148880dbfa04cd55a87febd7ea9bd7ebbd2e/docs/P01_VERIFICATION.md), [P01B Android acceptance](https://github.com/gauravprajapat-23/LifeOS/blob/c1c0148880dbfa04cd55a87febd7ea9bd7ebbd2e/docs/P01B_ANDROID_ACCEPTANCE.md).
