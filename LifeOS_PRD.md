# LifeOS --- Your Entire Life in One App

**PRD v1.0 \| Android-first \| Draft for implementation**

## 1. Vision

A private, offline-first personal operating system combining productivity, finances, wellness, memories and personal documents. Target students, professionals, households and self-improvement users. No mandatory account, custom backend or paid APIs. Core functionality works in airplane mode; ads and purchases require connectivity.

## 2. Product experience

Material 3, light/dark/AMOLED themes, English and Hindi, accessible text and contrast, adaptive phone/tablet layouts. Bottom navigation: Today, Planner, Add, Insights, Life. Skippable onboarding: choose modules, preferences, optional permissions, create first task or habit. Morning planning, daytime quick logging and evening reflection form the daily engagement loop. All notifications opt-in and configurable.

## 3. Functional requirements

Each numbered item is a required capability; every module must support applicable empty, populated, loading, error, permission-denied and recovery states. All writes must persist across restart. No fabricated statistics.

### LOS-F01 --- Today dashboard

User story: As a user, I want to manage today dashboard privately and reliably.

-   F01-01: Greeting/date.
-   F01-02: task summary.
-   F01-03: habit summary.
-   F01-04: life score.
-   F01-05: water/sleep summary.
-   F01-06: expense/budget summary.
-   F01-07: upcoming events.
-   F01-08: reorder/hide cards.
-   F01-09: quick add.
-   F01-10: morning/evening check-in.
-   F01-11: offline insights.
-   F01-12: reactive refresh.

**Acceptance:** All cards derive from real records and refresh after writes, including offline.

### LOS-F02 --- Planner

User story: As a user, I want to manage planner privately and reliably.

-   F02-01: Task CRUD and duplicate.
-   F02-02: day/week/month calendar.
-   F02-03: priorities.
-   F02-04: subtasks.
-   F02-05: recurrence.
-   F02-06: categories/tags/colors.
-   F02-07: due dates.
-   F02-08: local notifications.
-   F02-09: overdue management.
-   F02-10: snooze/reschedule.
-   F02-11: notes/attachments.
-   F02-12: search/filter/sort.
-   F02-13: completion history.
-   F02-14: reports.
-   F02-15: drag scheduling.
-   F02-16: optional device calendar.

**Acceptance:** Recurrence is idempotent; reboot, timezone changes and denied notification permission are handled.

### LOS-F03 --- Habits

User story: As a user, I want to manage habits privately and reliably.

-   F03-01: Custom habits.
-   F03-02: templates.
-   F03-03: custom frequency.
-   F03-04: positive/reduction habits.
-   F03-05: numeric and binary tracking.
-   F03-06: current/longest streak.
-   F03-07: heatmap.
-   F03-08: completion rate.
-   F03-09: reminders.
-   F03-10: badges.
-   F03-11: pause/archive.
-   F03-12: rest days.
-   F03-13: monthly reports.
-   F03-14: recovery suggestions.

**Acceptance:** Streaks respect schedules and rest days; edits preserve historical schedule semantics.

### LOS-F04 --- Diary and mood

User story: As a user, I want to manage diary and mood privately and reliably.

-   F04-01: Local entries.
-   F04-02: rich text.
-   F04-03: photos.
-   F04-04: voice recording.
-   F04-05: mood selection.
-   F04-06: emotion/activity tags.
-   F04-07: prompts.
-   F04-08: gratitude.
-   F04-09: search/calendar.
-   F04-10: private lock.
-   F04-11: trends.
-   F04-12: on-this-day.
-   F04-13: PDF/text export.
-   F04-14: reminders.

**Acceptance:** Private content never enters ads or logs; mood summaries are descriptive, not diagnostic.

### LOS-F05 --- Expense manager

User story: As a user, I want to manage expense manager privately and reliably.

-   F05-01: Income/expense.
-   F05-02: categories.
-   F05-03: cash/bank/wallet accounts.
-   F05-04: budgets.
-   F05-05: recurring expenses.
-   F05-06: subscription tracking.
-   F05-07: bills.
-   F05-08: savings.
-   F05-09: transfers.
-   F05-10: receipts.
-   F05-11: charts.
-   F05-12: CSV/PDF.
-   F05-13: currencies.
-   F05-14: budget alerts.
-   F05-15: comparisons.

**Acceptance:** Use integer minor units; transfers are excluded from income/expense; currencies remain separate without explicit rates.

### LOS-F06 --- Goals

User story: As a user, I want to manage goals privately and reliably.

-   F06-01: Short/long-term goals.
-   F06-02: categories.
-   F06-03: deadlines.
-   F06-04: milestones.
-   F06-05: numeric progress.
-   F06-06: linked tasks/habits.
-   F06-07: savings goals.
-   F06-08: vision board.
-   F06-09: reminders.
-   F06-10: celebrations.
-   F06-11: reflection.
-   F06-12: archive.

**Acceptance:** Progress is derived from real logs; linked actions cannot be double-counted.

### LOS-F07 --- Important dates

User story: As a user, I want to manage important dates privately and reliably.

-   F07-01: Birthdays.
-   F07-02: anniversaries.
-   F07-03: custom events.
-   F07-04: annual recurrence.
-   F07-05: optional contact import.
-   F07-06: countdowns.
-   F07-07: advance reminders.
-   F07-08: gifts.
-   F07-09: notes.
-   F07-10: dashboard.
-   F07-11: greeting templates.
-   F07-12: share sheet.

**Acceptance:** February 29 recurrence supports February 28 or March 1; reminders remain correct after reboot.

### LOS-F08 --- Document vault

User story: As a user, I want to manage document vault privately and reliably.

-   F08-01: PDF/image import.
-   F08-02: categories.
-   F08-03: encryption.
-   F08-04: PIN/biometrics.
-   F08-05: auto-lock.
-   F08-06: expiry alerts.
-   F08-07: camera capture.
-   F08-08: secure preview.
-   F08-09: metadata search.
-   F08-10: encrypted backup.
-   F08-11: explicit sharing.
-   F08-12: screenshot protection.
-   F08-13: offline scan/crop.
-   F08-14: deletion.

**Acceptance:** Authenticated encryption, Keystore-protected keys, no ads, no plaintext previews in recents; temporary shared files expire.

### LOS-F09 --- Water

User story: As a user, I want to manage water privately and reliably.

-   F09-01: Custom goal.
-   F09-02: quick amounts.
-   F09-03: bottle sizes.
-   F09-04: ml/litre.
-   F09-05: reminders.
-   F09-06: history.
-   F09-07: trends.
-   F09-08: edit/undo.
-   F09-09: widget.
-   F09-10: quiet hours.

**Acceptance:** Totals equal logged quantities; goals are user-defined, not medical recommendations.

### LOS-F10 --- Sleep

User story: As a user, I want to manage sleep privately and reliably.

-   F10-01: Manual bedtime/wake time.
-   F10-02: duration.
-   F10-03: subjective quality.
-   F10-04: goals.
-   F10-05: reminders.
-   F10-06: history.
-   F10-07: trends.
-   F10-08: naps.
-   F10-09: notes.
-   F10-10: optional Health Connect.
-   F10-11: consistency.
-   F10-12: widget.

**Acceptance:** Handle midnight, timezone and DST; no unsupported sleep-stage or medical claims.

### LOS-F11 --- Daily life score

User story: As a user, I want to manage daily life score privately and reliably.

-   F11-01: Weighted calculation.
-   F11-02: reactive updates.
-   F11-03: history.
-   F11-04: averages.
-   F11-05: breakdown.
-   F11-06: preferences.
-   F11-07: disabled-module exclusion.
-   F11-08: snapshots.
-   F11-09: suggestions.
-   F11-10: progress cards.

**Acceptance:** Normalize enabled applicable weights; distinguish missing data from incomplete activity; version historical scores.

### LOS-F12 --- Widgets

User story: As a user, I want to manage widgets privately and reliably.

-   F12-01: Score.
-   F12-02: tasks.
-   F12-03: habits.
-   F12-04: water quick add.
-   F12-05: expenses.
-   F12-06: events.
-   F12-07: goals.
-   F12-08: shortcuts.
-   F12-09: themes.
-   F12-10: sizes.
-   F12-11: refresh.
-   F12-12: privacy mode.

**Acceptance:** Widget writes use the same repository and idempotency rules; sensitive content hidden by default.

### LOS-F13 --- LifeOS Wrapped

User story: As a user, I want to manage lifeos wrapped privately and reliably.

-   F13-01: Yearly/monthly/quarterly recap.
-   F13-02: task totals.
-   F13-03: streaks.
-   F13-04: goals.
-   F13-05: finance.
-   F13-06: mood.
-   F13-07: wellness.
-   F13-08: milestones.
-   F13-09: animated stories.
-   F13-10: share cards.
-   F13-11: PDF.
-   F13-12: privacy filters.
-   F13-13: archive.

**Acceptance:** Real date-bounded statistics only; preview and approve shared fields; handle insufficient data.

### LOS-F14 --- Offline insights

User story: As a user, I want to manage offline insights privately and reliably.

-   F14-01: Local rules.
-   F14-02: period comparisons.
-   F14-03: habits.
-   F14-04: spending.
-   F14-05: sleep.
-   F14-06: goals.
-   F14-07: mood.
-   F14-08: cross-module patterns.
-   F14-09: suggestions.
-   F14-10: explanations.
-   F14-11: minimum samples.
-   F14-12: dismiss/preferences.

**Acceptance:** Show date range and calculation; suppress insufficient data and unsupported causal claims.

### Daily score specification

Default weights: tasks 25%, habits 25%, sleep 15%, water 10%, goals 10%, financial check-in 10%, reflection 5%. Each component is bounded 0--100. Weighted mean over applicable recorded components; show coverage and unavailable score when no applicable data exists. Finance measures check-in, not wealth; score is not a measure of personal worth.

### Foundation modules

-   F15 onboarding and personalization; F16 global search; F17 notification management; F18 backup/export/restore; F19 security; F20 settings; F21 monetization; F22 achievements; F23 localization/accessibility; F24 diagnostics/performance; F25 help/legal.

## 4. Architecture

Flutter/Dart, Riverpod, GoRouter, SQLite/Drift, modular presentation/application/domain/data layers. Android Keystore, audited authenticated encryption, BiometricPrompt, Storage Access Framework, local notifications, WorkManager, native Kotlin/Glance widgets. AdMob and Google Play Billing isolated from core. Select compatible package versions during foundation. No mandatory Firebase or remote database. Optional Health Connect and calendar integrations require explicit permissions.

## 5. Data model

Local entities: user_preferences, enabled_modules, tasks, subtasks, task_occurrences, task_categories, habits, habit_logs, journal_entries, journal_attachments, mood_logs, financial_accounts, transactions, transaction_categories, budgets, recurring_transactions, goals, goal_milestones, goal_logs, important_events, vault_documents, water_logs, sleep_logs, life_score_snapshots, insight_records, achievements, reminders, recap_snapshots, widget_settings, premium_entitlements, backup_history, schema_migrations. Stable IDs, timestamps, foreign keys, indexes, transactional writes, migration tests. Store local dates and timezone context where recurrence requires it.

## 6. Security and recovery

Encrypt sensitive records and attachments; protect keys with Keystore; no sensitive logs or ad payloads. Optional app lock, mandatory vault protection, auto-lock, protected previews. Password-encrypted portable backup with authenticated manifest, schema validation, staging and atomic restore; test interrupted operations, wrong password and corruption. Exclude sensitive files from automatic unencrypted platform backups. Explain device loss/uninstall risk. Export and deletion remain free. No security claims until verified.

## 7. Monetization

Free: all essential modules, basic widgets/insights/recap, security and backup. Pro: ad-free, premium themes/widgets, advanced reports/insights, customization and recap styles. Proposed India prices (validate): INR 99/month, 599/year, 1499 lifetime. Use Play Billing, restore purchases, acknowledge transactions, reconcile cached entitlements online. Backend-free verification has fraud and revocation limitations. Never lock existing data behind payment. Native/banner ads only on appropriate non-sensitive screens; optional rewarded customization; tightly capped interstitials only at natural transitions; no app-open ads initially. No ads in vault, diary, editing, backup or purchase flows. Consent and SDK disclosures required. Ad failure must not block core use.

## 8. Development roadmap

-   LOS-P00: Product specification, repository, tracker.
-   LOS-P01: Flutter architecture and database.
-   LOS-P02: Design system.
-   LOS-P03: Onboarding and navigation.
-   LOS-P04: Planner and reminders.
-   LOS-P05: Habits and streaks.
-   LOS-P06: Dashboard integration.
-   LOS-P07: Diary and mood.
-   LOS-P08: Finance.
-   LOS-P09: Goals and important dates.
-   LOS-P10: Secure vault.
-   LOS-P11: Water and sleep.
-   LOS-P12: Life score.
-   LOS-P13: Offline insights.
-   LOS-P14: Native widgets.
-   LOS-P15: Wrapped recap.
-   LOS-P16: Backup, restore and export.
-   LOS-P17: Ads and subscriptions.
-   LOS-P18: Accessibility and localization.
-   LOS-P19: Security and performance audit.
-   LOS-P20: Full regression.
-   LOS-P21: Android release preparation.

MVP: planner, habits, dashboard, reminders, water, basic goals and secure backup. Establish encryption and backup architecture early, before sensitive modules. Independent work may run in parallel after shared interfaces stabilize. Full release estimate 4--5 months or longer, subject to staffing and verification.

## 9. Screen inventory

Proposed 103 views: onboarding (7), dashboard (5), planner (8), habits (7), diary (7), finance (10), goals (6), events (6), vault (8), water (4), sleep (5), score (4), insights (4), recaps (4), widgets (2), settings (9), monetization (3), support (4). Validate exact screen count during design. Each module needs list/overview, detail/editor, relevant history/settings and recovery states.

## 10. Performance and quality

Proposed targets: cold start \<2s, warm \<1s, 60 FPS, common DB reads \<100ms, dashboard \<500ms after initialization, ordinary memory \<200MB, download \<60MB, crash-free sessions 99.8%. Benchmark on defined physical devices. Test 100,000 transactions and 10,000 tasks. No known reproducible data loss.

QA gates: onboarding; restart/process death; airplane mode; recurrence; notifications; streaks; finance arithmetic; diary encryption; vault security; goals; water/sleep; score; insights; widgets; recap; backup/restore; interrupted restore; migrations; purchases; ad failure; permission denial; accessibility; tablet/small screen; low memory; timezone/DST; release build; security regression; end-to-end journey. Record commands, evidence and blockers; never mark untested work complete.

## 11. Success metrics

Aspirational targets: onboarding 80%, first activity 70%, D1 retention 45%, D7 25%, D30 15%, DAU/MAU 30%, 2--4 daily sessions, premium conversion 1--3%, store rating 4.5+. Detailed aggregate retention needs optional privacy-preserving telemetry or research; local records alone cannot provide global metrics. Revenue is not guaranteed.

## 12. Release checklist

Signed Android App Bundle; adaptive icon/splash; screenshots and feature graphic; privacy policy/terms; accurate Data Safety including SDKs; content rating; current target API, billing and ads policies; consent; physical-device regression; no critical/high security defects. Verify current Play requirements before submission. No guaranteed approval.

## 13. Future scope

Focus timer, notes, fitness, study, travel, meals, household inventory, career, reading, digital wellbeing, optional on-device AI, desktop companion and optional user-controlled sync. Do not delay core release for these.

## 14. LOS-P00 initialization

Finalize PRD; verify name/trademark; initialize repository; commit PRD and DEVELOPMENT_TRACKER.md; create ARCHITECTURE.md, SECURITY_REQUIREMENTS.md, DESIGN_SYSTEM.md, TEST_PLAN.md, RELEASE_CHECKLIST.md and README.md; define dependencies; verify Flutter/Android toolchain; approve foundation. All implementation remains pending until verified.

## 15. Non-negotiable rules

No mandatory backend/account/paid API; no dummy features or fake statistics; preserve user data; isolate private data from ads; no unnecessary permissions; no CI, deployment or publishing without authorization; parallelize independent tasks safely; document verification before completion. Product name, prices, weights, screen count, schedule and stack are proposed, not validated market facts.
