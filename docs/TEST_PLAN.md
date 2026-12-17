# LifeOS test and verification plan

P00-08 • Based on [LifeOS PRD](LifeOS_PRD.md) and [development tracker](DEVELOPMENT_TRACKER.md), especially QA-01 through QA-28.

This is a planned test specification, not execution evidence. No test, environment, physical device or release result is implied by creating this file.

## Test approach

Use deterministic synthetic data only. Never put actual personal records, private documents, Play credentials, passwords or ad identifiers in fixtures, screenshots or logs. Mock time via injected clock/time-zone source; test real SQLite/Drift migrations with temporary on-disk copies, not only in-memory mocks. Test Android integration of Keystore/biometrics, file permissions, native reminders and widgets on devices/emulators where applicable; simulator mocks alone cannot prove security or platform behavior.

| Level | Scope | Expected artifact |
|---|---|---|
| Unit | Recurrence, schedules/streaks, currency arithmetic, score and insight rules, parsing/validation, idempotency and date handling | Assertions, reproducible fixed fixtures, summary |
| Repository | Real SQLite transactions, foreign keys, indexes, constraints, reactive invalidation, migration, rollback, persisted data after reopen | Temporary fixture schema/seed version, database integrity and record counts |
| Widget | Actual Flutter components, form validation, navigation, data/error/empty states, theme and locale, semantic labels, scaling | Test output, applicable screenshot evidence |
| Integration | Persistence across restart, complete user journey, permission and network failure, storage/recovery, native integrations | Runner + device, logs, before/after evidence |
| Security | Tamper/invalidation, screenshot/recents, unauthorized access, log/network audit, backup exposure | Sanitized findings and mitigation retest; no sensitive contents |
| Performance | Release/profile measurements on agreed Android devices with representative and stress datasets | Run methodology and distributions, versions, traces |
| Manual physical-device | TalkBack, launcher widgets, reboot, real process death, Play test purchases, permissions, hardware authentication, layout | Device model/API, steps, observed result, screenshots with synthetic data |

At the start of every batch identify affected tracker IDs and prior regressions. Write or update tests with feature work, execute available local checks before committing, and record failures or blocks. Do not trigger CI, deploy or publish.

### Local commands (once the Flutter project and dependencies exist)

Use repository root, selected and recorded Flutter SDK, Android toolchain and lockfile. Install/resolve packages only with allowed network access. For schema/generated sources use their documented generator command when present.

```sh
flutter --version
dart --version
flutter doctor -v
java -version
flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
flutter devices
flutter test integration_test -d DEVICE_ID
flutter build apk --debug
```

Execute only commands whose referenced directories and tools exist, and record any unavailable command as not run with its blocker. Test suites under `test/` should run unit, repository and widget cases without a paid or required remote service. Run device-specific integration tests separately, and do not substitute a desktop unit run for Android acceptance. Add a profile benchmark command and release signing validation during the appropriate phase. Do not commit generated build outputs or personal environment files.

## Test data and edge conditions

Maintain fixtures per feature: missing/disabled/empty states; representative records; duplicates; boundary dates and amounts; malformed input/files; long Unicode/Hindi strings. Use at least 10,000 tasks and 100,000 transactions for stress fixtures. Include timestamp/time-zone context for local-date calculations. Preserve migration fixtures by prior schema version. Include intentional interrupted-write, full-disk, corruption, denied permission, invalid key and failed purchase scenarios; confirm no permanent partial state and clear recovery.

## Acceptance matrix

Each scenario below requires expected/actual results, command or steps, runner/device, version/commit, date and result. Complete all detailed PRD requirements within the stated module gate; representative scenarios do not replace the detailed tracker rows.

| Gate | Requirements | Test case and pass criterion |
|---|---|---|
| QA-01 Onboarding | F15/F20, P03 | Fresh launch with internet absent. Skip optional setup/notifications; choose modules and preferences; create first task/habit. Restart and verify persisted preferences/activity; repeated resume must not duplicate it. |
| QA-02 Restart/process death | All persistence | Save records, kill process during committed and uncommitted writes, relaunch/reboot. Committed records survive; interrupted work is recovered/rolled back; no inconsistent counts. |
| QA-03 Airplane mode | Offline-first | Enable airplane mode at startup and during use; create/edit/read/search/filter valid records in available modules; core UI remains usable; paid/network actions explain failure without blocking. |
| QA-04 Recurrence | F02, F07, F05 recurring | Generate repeated task occurrences with repeated scheduler calls, monthly boundaries, skipped leap day, edits and duplicate creation; deterministic unique occurrences and unchanged historical records; events use selected Feb 28/Mar 1 policy. |
| QA-05 Notifications | F17, F02/03/04/07/09/10 | Grant/deny/revoke permissions, create/snooze/reschedule/cancel, reboot, change zone/clock and enter quiet hours. No duplicate or obsolete notifications; denied state has fallback. Verify real OS delivery where expected, not just database records. |
| QA-06 Streaks | F03/F22 | Binary/numeric positive and reduction habits with rest days, pause/archive and schedule edits. Test current and longest streak against fixture calendar; history uses original schedule; achievements are idempotent. |
| QA-07 Finance | F05 | Verify exact integer minor units, independent currency totals, recurrence, overdraft/category policy, budgets, account transfers and duplicate reversal. Transfer decreases one account/increases another but never counts in income/expense. Reconcile CSV/PDF values to stored records. |
| QA-08 Diary encryption | F04/F19 | Save synthetic text/photos/audio, close/lock/reopen, inspect storage/logs/ad payloads while locked, corrupt ciphertext and test invalidated key. No plaintext content leaks; tamper fails safely; locked search/preview redacted; exports only after explicit authorization. |
| QA-09 Vault security | F08/F19 | Import PDF/image, preview, search, camera/crop, background/timeout, lock/re-auth, share and expire temporary files, delete. Tampered data must not decrypt; screenshot/recents must be protected where supported; no ads; no stale temporary files. Device integration required. |
| QA-10 Goals | F06/F07 | Create targets/milestones, link task/habit and log numeric progress; rerun same action, modify source log, archive. Progress accurately derived and not double-counted, reminders and countdowns consistent. |
| QA-11 Wellness | F09/F10 | Log and edit/undo water with explicit user goal and units; verify exact sums. Test sleep across midnight, DST, zone changes, naps and invalid end/start. Optional permissions denied still allow manual logging. No medical recommendations or fabricated sleep data. |
| QA-12 Life score | F11, PRD score | Known sample task 80/habit 60 with all other components unrecorded gives weighted mean 70, coverage 50% if all enabled/applicable; disabling habits recalculates over tasks alone (80). Include explicit incomplete value 0 vs missing/null, all missing (unavailable), 0/100 bounds and versioned snapshots. Test reactive updates and coverage denominator definition. |
| QA-13 Insights | F14 | Empty, too-small, sufficient and changed sample windows; exact denominators/ranges, comparison values and dismiss preferences. Suppress insufficient evidence and avoid unsupported causation. |
| QA-14 Widgets | F12 | Create multiple native widget instances, privacy default, update/edit source records, process/reboot, tap duplicate action quickly, change themes/sizes. Values consistent with app, writes idempotent and sensitive content hidden by default. Launcher testing mandatory. |
| QA-15 Recap | F13 | Quarter/month/year boundaries, empty/insufficient, edited history and multiple currencies; reconcile totals to source logs; preview approved share fields, ensure excluded fields absent in exports. |
| QA-16 Backup/restore | F18/F19 | Export portable encrypted snapshot from synthetic source, restore into clean install, compare semantic records/attachments/constraints; incorrect password/tamper rejected before replacement; free user succeeds; no plaintext sensitive temp/backups. |
| QA-17 Interrupted restore | F18 | Inject failure before/after validation and during staging/commit; test low storage, malformed metadata, wrong password, unsupported schema, path traversal and truncated archive. Original store remains valid or complete recovery is deterministic; no partial replacement or untrusted paths. |
| QA-18 Migrations | P01/P16 | Open fixture for every supported old schema version, migrate with valid records, enforce foreign keys and constraints, reopen and compare semantic data; rollback simulated failure and retry safely. No destructive silent migration. |
| QA-19 Purchases | F21, P17 | Test store's real licensed/test account environment: pending/cancel/decline, acknowledge eligible purchase once, restore, refund/revocation and offline cache expiry. No grant from unverified local preference; no lost core access. Backend-free limitations documented. |
| QA-20 Ad failure | F21, P17 | Use test IDs; decline consent, simulate no-fill/network/SDK failures; ensure bounded frequency and eligible Pro suppression, no ads in sensitive/edit/restore/purchase flows, no private data in requests, core stays usable. |
| QA-21 Permission denial | F17/F19 | Deny/revoke notifications, contacts, calendar, camera/audio, storage/file picker, optional Health Connect and other currently used permissions. Explain purpose, support fallback, no unnecessary requests or permission loops. |
| QA-22 Accessibility | F23, P02/P18 | Both locales, TalkBack actions and order, large text, all themes and contrast, focus/keyboard, chart text equivalents and gesture alternatives. No important text clipped or invisible; no color-only meaning. |
| QA-23 Layout | F23 | Compact phone (target 320 logical px), typical phone, tablet/landscape, keyboard/open sheet/safe area and font scale. No overflow, obstructed controls, duplicate scrollbars or layout regressions. |
| QA-24 Low memory/storage | F24 | Seed stress data, simulate low memory/process eviction and storage failure on writes/import/backup, relaunch and verify original data remains usable; no unbounded list/image loading. |
| QA-25 Time zone/DST | F02/F03/F07/F10/F17 | Repeat across midnight, local-day shifts, leap years, DST gap/overlap and travel zones. Validate intended wall-clock schedule and unambiguous persisted instants, no duplicate reminders. |
| QA-26 Release build | P21 | Local signed AAB generated/checks pass with secure owner-controlled signing; install release-variant artifact through authorized internal route, reproduce offline regression; verify build metadata and no dev/test ad settings or secrets. No submission without authorization. |
| QA-27 Security regression | F19, P19 | Audit permissions/backup rules/SDK data flows, file traversal, tamper, invalid keys, unauthorized screen access, logs, share expiration and stored sensitive data; retest mitigations on supported devices. No open critical/high defects. |
| QA-28 End-to-end | F01–F25 | Fresh-install journey: offline onboarding, task + habit completion/dashboard refresh, goal/water/finance/diary/event interactions, optional widget, score/insights/recap, backup/restore, restart and review data; separately test monetization when network permitted. Every enabled feature must be actual functionality. |

## Numerical and persistence regression details

- Score default weights in PRD: tasks/habits 25/25, sleep 15, water/goals/finance check-in 10/10/10, reflection 5. Test available enabled components only in weighted mean; define and display coverage consistently. Example all enabled/applicable with recorded task 0 and habit 100 yields score 50 and coverage 50%; missing task instead yields score 100 and coverage 25%. Version weights and snapshots. Finance means check-in, not wealth.
- Currency fixture: INR opening A ₹100.00, B ₹0; expense ₹12.35 then transfer ₹20.00 A→B. A ₹67.65, B ₹20.00, total ₹87.65; expense ₹12.35, transfer excluded, no income. Currency totals not aggregated without explicit rates.
- Use an explicit scheduler clock and immutable local schedule history fixture. Retest scheduling, notifications, statistics and recap around leap-year boundaries, duplicate taps and restart.
- Reactivity: perform write via each in-app/native action, await committed state, verify dashboard/query change, then reopen backing store and repeat assertion. UI success indicates durable write, not just optimistic feedback.
- Corruption: modify synthetic authenticated ciphertext/manifest bytes and invalid format/schema versions. Reject or enter controlled recovery; never wipe valid original data automatically.

## Performance and device acceptance

PRD proposed targets are release gates to review with owner, not existing measurements.

| Metric | Proposed target | Measurement |
|---|---|---|
| Cold/warm startup | <2s / <1s | Profile/release build, distinguish process cold and warm, measure first interactive screen across repeated runs |
| Frames | 60 FPS target | Record frame timing and jank in scroll/chart/edit flows; capture device refresh rate |
| Common DB reads | <100ms | Real repository queries with representative/stress records, collect latency spread |
| Dashboard | <500ms after initialization | Time repository query through reactive UI ready |
| Ordinary memory | <200 MB | Record measurement method (e.g. process PSS or consistent profiler metric) and peak/steady states |
| Download | <60 MB | Actual device-specific release delivery size estimation; distinguish AAB file size |
| Crash-free sessions | 99.8% aspirational | Track privacy-preserving authorized aggregate evidence; no claim from local tests alone |

Choose low/mid-range physical Android phone, current supported phone and tablet (record actual models/API; no invented device availability). Cover supported minimum and target API behaviors via emulators plus physical tests. Benchmark representative and largest synthetic datasets; record tool versions, build mode, runtime conditions, cold/warm methodology and median/range/p95 where suitable. Late release verification must rerun impacted tests after changes.

## Evidence and defect procedure

Tracker statuses are authoritative; no test passed solely because source exists. Record: task/gate ID, phase and requirement, commit reference, environment/tool versions, command or numbered steps, expected and actual, result, sanitized evidence path, device class, date and tester, defect ID and retest. Only mark VERIFIED once all applicable acceptance criteria and evidence are present. Mark BLOCKED with exact reason and owner, FAILED for executed failures; not run is not passing.

Critical: data loss, unauthorized access to sensitive data, unusable app startup; high: core workflows broken or serious security/recovery/integrity issues; medium/low: lower-impact defects. Security critical/high severity and unresolved core failures block release. Regression and device acceptance remain separately evidenced.
