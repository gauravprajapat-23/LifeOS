# LifeOS screen and navigation inventory

Planning snapshot: 17 December 2026 (IST) | Branch: `development/lifeos-foundation` | [Source commit](https://github.com/gauravprajapat-23/LifeOS/commit/c1c0148880dbfa04cd55a87febd7ea9bd7ebbd2e).

The PRD proposes exactly 103 views; this is a proposed design inventory (including sheets and settings), not an assertion of implemented screens or exact final routes. Routes are illustrative logical paths; during P02/P03 map to GoRouter and prevent direct access to disabled/locked modules. All 103 PENDING. Foundation informational routes are not counted as verified product screens.

Shared screen acceptance: appropriate empty/loading/populated/error/permission-denied/recovery states; persisted writes; accessible interactions, 320 logical px/tablet, English/Hindi, three themes. No ads on sensitive/locked/edit/backup/purchase flows; cleared private views on lock. Each screen evidence: designer review, widget test, physical-device screenshot, QA IDs and commit.

## Onboarding (7 views) — P03; F15/F20

| View ID | View / sheet | Proposed route | Privacy class | Acceptance | Status |
| --- | --- | --- | --- | --- | --- |
| SCR-ONB-01 | Welcome | /onb/welcome | public | Explain offline-first and skip | PENDING |
| SCR-ONB-02 | Module selection | /onb/module-selection | public | Enable/disable modules; preserve data | PENDING |
| SCR-ONB-03 | Locale and theme | /onb/locale-and-theme | public | Preview and persist English/Hindi and themes | PENDING |
| SCR-ONB-04 | Privacy overview | /onb/privacy-overview | public | Explain local data and device-loss risk | PENDING |
| SCR-ONB-05 | Permissions education | /onb/permissions-education | public | Opt-in only, denied fallback | PENDING |
| SCR-ONB-06 | First activity | /onb/first-activity | public | Create real task/habit through destination repository | PENDING |
| SCR-ONB-07 | Finish/resume | /onb/finish-resume | public | Persist completion, resume to Today | PENDING |

## Dashboard (5 views) — P06; F01/F16

| View ID | View / sheet | Proposed route | Privacy class | Acceptance | Status |
| --- | --- | --- | --- | --- | --- |
| SCR-TOD-01 | Today overview | /tod/today-overview | mixed | Reactive real task/habit cards; later cards gated | PENDING |
| SCR-TOD-02 | Card customization | /tod/card-customization | mixed | Reorder/hide, persist | PENDING |
| SCR-TOD-03 | Quick add sheet | /tod/quick-add-sheet | mixed | Dispatch to enabled feature, one durable write | PENDING |
| SCR-TOD-04 | Morning/evening check-in | /tod/morning-evening-check-in | mixed | Save local date check-in | PENDING |
| SCR-TOD-05 | Global search | /tod/global-search | mixed | Enabled and unlocked sources only | PENDING |

## Planner (8 views) — P04; F02/F17

| View ID | View / sheet | Proposed route | Privacy class | Acceptance | Status |
| --- | --- | --- | --- | --- | --- |
| SCR-PLN-01 | Day view | /pln/day-view | personal | Accurate due/overdue and completed list | PENDING |
| SCR-PLN-02 | Week view | /pln/week-view | personal | Week boundaries and keyboard/gesture alternatives | PENDING |
| SCR-PLN-03 | Month calendar | /pln/month-calendar | personal | Month/year boundaries and real occurrences | PENDING |
| SCR-PLN-04 | Task editor | /pln/task-editor | personal | CRUD, duplicate and validation | PENDING |
| SCR-PLN-05 | Task detail | /pln/task-detail | personal | Subtasks, notes, attachments, completion | PENDING |
| SCR-PLN-06 | Repeat and reminder | /pln/repeat-and-reminder | personal | Stable occurrences; opt-in and quiet hours | PENDING |
| SCR-PLN-07 | Category and filter | /pln/category-and-filter | personal | Tags, sort and category CRUD | PENDING |
| SCR-PLN-08 | Completion history | /pln/completion-history | personal | Real date-range reports | PENDING |

## Habits (7 views) — P05; F03/F22

| View ID | View / sheet | Proposed route | Privacy class | Acceptance | Status |
| --- | --- | --- | --- | --- | --- |
| SCR-HAB-01 | Habit overview | /hab/habit-overview | personal | Today schedule and binary/numeric log | PENDING |
| SCR-HAB-02 | Habit editor | /hab/habit-editor | personal | Frequency, positive/reduction, units | PENDING |
| SCR-HAB-03 | Template picker | /hab/template-picker | personal | Instantiate editable real habit | PENDING |
| SCR-HAB-04 | Habit detail | /hab/habit-detail | personal | Streak and history from logs | PENDING |
| SCR-HAB-05 | Heatmap and report | /hab/heatmap-and-report | personal | Accessible legend and denominator | PENDING |
| SCR-HAB-06 | Schedule/rest/pauses | /hab/schedule-rest-pauses | personal | Revision semantics preserved | PENDING |
| SCR-HAB-07 | Achievements/archive | /hab/achievements-archive | personal | Real award and archive history | PENDING |

## Diary (7 views) — P07; F04/F19

| View ID | View / sheet | Proposed route | Privacy class | Acceptance | Status |
| --- | --- | --- | --- | --- | --- |
| SCR-DIA-01 | Diary timeline | /dia/diary-timeline | locked | Authorized entries and empty state | PENDING |
| SCR-DIA-02 | Entry editor | /dia/entry-editor | locked | Rich text, prompts and gratitude; draft handling | PENDING |
| SCR-DIA-03 | Entry detail | /dia/entry-detail | locked | Authorized read/modify/delete | PENDING |
| SCR-DIA-04 | Media capture | /dia/media-capture | locked | Permission/cancel/cleanup | PENDING |
| SCR-DIA-05 | Mood logger | /dia/mood-logger | locked | Subjective labels and tags | PENDING |
| SCR-DIA-06 | Diary calendar/search | /dia/diary-calendar-search | locked | Only unlocked results | PENDING |
| SCR-DIA-07 | Trends and export | /dia/trends-and-export | locked | Descriptive trends and confirmed export | PENDING |

## Finance (10 views) — P08; F05

| View ID | View / sheet | Proposed route | Privacy class | Acceptance | Status |
| --- | --- | --- | --- | --- | --- |
| SCR-FIN-01 | Finance overview | /fin/finance-overview | sensitive | Currency-separated totals | PENDING |
| SCR-FIN-02 | Transaction list | /fin/transaction-list | sensitive | Paged real ledger with filters | PENDING |
| SCR-FIN-03 | Transaction editor | /fin/transaction-editor | sensitive | Income/expense integer minor units | PENDING |
| SCR-FIN-04 | Accounts | /fin/accounts | sensitive | Cash/bank/wallet CRUD balances | PENDING |
| SCR-FIN-05 | Transfer editor | /fin/transfer-editor | sensitive | Atomic transfer, no income/expense inflation | PENDING |
| SCR-FIN-06 | Categories | /fin/categories | sensitive | Category CRUD, historical references | PENDING |
| SCR-FIN-07 | Budgets | /fin/budgets | sensitive | Period limits and exact alerts | PENDING |
| SCR-FIN-08 | Bills and subscriptions | /fin/bills-and-subscriptions | sensitive | Recurring idempotent records | PENDING |
| SCR-FIN-09 | Receipt detail | /fin/receipt-detail | sensitive | Encrypted receipt import/preview | PENDING |
| SCR-FIN-10 | Reports and export | /fin/reports-and-export | sensitive | Reconciled charts CSV/PDF, explicit share | PENDING |

## Goals (6 views) — P09; F06

| View ID | View / sheet | Proposed route | Privacy class | Acceptance | Status |
| --- | --- | --- | --- | --- | --- |
| SCR-GOL-01 | Goals overview | /gol/goals-overview | personal | Active/archive filters | PENDING |
| SCR-GOL-02 | Goal editor | /gol/goal-editor | personal | Target/unit/category/deadline | PENDING |
| SCR-GOL-03 | Goal detail | /gol/goal-detail | personal | Real linked progress and history | PENDING |
| SCR-GOL-04 | Milestone editor | /gol/milestone-editor | personal | Validated milestones | PENDING |
| SCR-GOL-05 | Vision board | /gol/vision-board | personal | Private image lifecycle | PENDING |
| SCR-GOL-06 | Reflection and archive | /gol/reflection-and-archive | personal | Persist reflection, preserve history | PENDING |

## Events (6 views) — P09; F07

| View ID | View / sheet | Proposed route | Privacy class | Acceptance | Status |
| --- | --- | --- | --- | --- | --- |
| SCR-EVT-01 | Upcoming events | /evt/upcoming-events | personal | Countdowns displayed from source | PENDING |
| SCR-EVT-02 | Event editor | /evt/event-editor | personal | Birthdays/anniversaries/custom | PENDING |
| SCR-EVT-03 | Event detail | /evt/event-detail | personal | Notes and gifts | PENDING |
| SCR-EVT-04 | Annual recurrence | /evt/annual-recurrence | personal | Leap-day policy and reminders | PENDING |
| SCR-EVT-05 | Contacts import | /evt/contacts-import | personal | Optional, denied manual fallback | PENDING |
| SCR-EVT-06 | Greeting preview | /evt/greeting-preview | personal | Selected share content only | PENDING |

## Vault (8 views) — P10; F08/F19

| View ID | View / sheet | Proposed route | Privacy class | Acceptance | Status |
| --- | --- | --- | --- | --- | --- |
| SCR-VLT-01 | Vault authentication | /vlt/vault-authentication | mandatory lock | Session guard, PIN/biometrics; no bypass | PENDING |
| SCR-VLT-02 | Vault list | /vlt/vault-list | mandatory lock | Metadata only while authorized | PENDING |
| SCR-VLT-03 | Import picker | /vlt/import-picker | mandatory lock | SAF MIME/size checks | PENDING |
| SCR-VLT-04 | Capture and crop | /vlt/capture-and-crop | mandatory lock | Camera opt-in; temp cleanup | PENDING |
| SCR-VLT-05 | Document detail | /vlt/document-detail | mandatory lock | Category/expiry; private metadata | PENDING |
| SCR-VLT-06 | Secure preview | /vlt/secure-preview | mandatory lock | Protected recents/screenshots where supported | PENDING |
| SCR-VLT-07 | Share confirmation | /vlt/share-confirmation | mandatory lock | Scoped grant, expiry and cleanup | PENDING |
| SCR-VLT-08 | Vault security and recovery | /vlt/vault-security-and-recovery | mandatory lock | Auto-lock, key-loss guidance and deletion | PENDING |

## Water (4 views) — P11; F09

| View ID | View / sheet | Proposed route | Privacy class | Acceptance | Status |
| --- | --- | --- | --- | --- | --- |
| SCR-WAT-01 | Water overview | /wat/water-overview | sensitive | User-defined goal and quick amount | PENDING |
| SCR-WAT-02 | Amount and bottle settings | /wat/amount-and-bottle-settings | sensitive | Validate units; persist presets | PENDING |
| SCR-WAT-03 | Water history | /wat/water-history | sensitive | Edit/undo by local date | PENDING |
| SCR-WAT-04 | Water trends and reminders | /wat/water-trends-and-reminders | sensitive | Actual totals and quiet hours | PENDING |

## Sleep (5 views) — P11; F10

| View ID | View / sheet | Proposed route | Privacy class | Acceptance | Status |
| --- | --- | --- | --- | --- | --- |
| SCR-SLP-01 | Sleep overview | /slp/sleep-overview | sensitive | Real duration and subjective quality | PENDING |
| SCR-SLP-02 | Log editor | /slp/log-editor | sensitive | Start/end, nap, timezone, notes | PENDING |
| SCR-SLP-03 | History | /slp/history | sensitive | Date-context preserved | PENDING |
| SCR-SLP-04 | Trends/consistency | /slp/trends-consistency | sensitive | No unsupported sleep-stage claims | PENDING |
| SCR-SLP-05 | Goals and optional integration | /slp/goals-and-optional-integration | sensitive | Health Connect opt-in, manual fallback | PENDING |

## Life score (4 views) — P12; F11

| View ID | View / sheet | Proposed route | Privacy class | Acceptance | Status |
| --- | --- | --- | --- | --- | --- |
| SCR-SCR-01 | Score overview | /scr/score-overview | mixed | Score/coverage or unavailable | PENDING |
| SCR-SCR-02 | Breakdown | /scr/breakdown | mixed | Weighted components, recorded vs missing | PENDING |
| SCR-SCR-03 | History | /scr/history | mixed | Versioned snapshots and averages | PENDING |
| SCR-SCR-04 | Score preferences | /scr/score-preferences | mixed | Validate weights, disabled module exclusion | PENDING |

## Insights (4 views) — P13; F14

| View ID | View / sheet | Proposed route | Privacy class | Acceptance | Status |
| --- | --- | --- | --- | --- | --- |
| SCR-INS-01 | Insights feed | /ins/insights-feed | mixed | Eligible rules only | PENDING |
| SCR-INS-02 | Insight detail | /ins/insight-detail | mixed | Range, sample, method and suggestion | PENDING |
| SCR-INS-03 | Compare periods | /ins/compare-periods | mixed | Like-for-like actual values | PENDING |
| SCR-INS-04 | Preferences and dismissed | /ins/preferences-and-dismissed | mixed | Persist dismiss and enable flags | PENDING |

## Recaps (4 views) — P15; F13

| View ID | View / sheet | Proposed route | Privacy class | Acceptance | Status |
| --- | --- | --- | --- | --- | --- |
| SCR-RCP-01 | Period chooser | /rcp/period-chooser | mixed | Monthly/quarterly/yearly boundaries | PENDING |
| SCR-RCP-02 | Recap story | /rcp/recap-story | mixed | Real totals and reduced motion | PENDING |
| SCR-RCP-03 | Share/export preview | /rcp/share-export-preview | mixed | Privacy filtered approved fields | PENDING |
| SCR-RCP-04 | Archive | /rcp/archive | mixed | Versioned snapshots; reopen/delete | PENDING |

## Widgets (2 views) — P14; F12

| View ID | View / sheet | Proposed route | Privacy class | Acceptance | Status |
| --- | --- | --- | --- | --- | --- |
| SCR-WDG-01 | Widget gallery | /wdg/widget-gallery | mixed | Available sizes and safe preview | PENDING |
| SCR-WDG-02 | Widget configuration | /wdg/widget-configuration | mixed | Theme, privacy and actions | PENDING |

## Settings (9 views) — P03 + P16/P18; F18/F19/F20/F23

| View ID | View / sheet | Proposed route | Privacy class | Acceptance | Status |
| --- | --- | --- | --- | --- | --- |
| SCR-SET-01 | Life/settings hub | /set/life-settings-hub | mixed | Enabled modules and sections | PENDING |
| SCR-SET-02 | Module preferences | /set/module-preferences | mixed | Toggle preserves data | PENDING |
| SCR-SET-03 | Appearance and language | /set/appearance-and-language | mixed | Themes, locale and scale | PENDING |
| SCR-SET-04 | Notifications | /set/notifications | mixed | Permission education and quiet hours | PENDING |
| SCR-SET-05 | Security and app lock | /set/security-and-app-lock | mixed | Auth configuration and recovery | PENDING |
| SCR-SET-06 | Backup and restore | /set/backup-and-restore | mixed | Free portable authenticated recovery | PENDING |
| SCR-SET-07 | Export/delete data | /set/export-delete-data | mixed | Explicit preview and confirmation | PENDING |
| SCR-SET-08 | Privacy and consent | /set/privacy-and-consent | mixed | Review disclosures, choices and permissions | PENDING |
| SCR-SET-09 | Diagnostics | /set/diagnostics | mixed | Redacted app health and export preview | PENDING |

## Monetization (3 views) — P17; F21

| View ID | View / sheet | Proposed route | Privacy class | Acceptance | Status |
| --- | --- | --- | --- | --- | --- |
| SCR-MON-01 | Pro comparison | /mon/pro-comparison | public | Transparent free/Pro features | PENDING |
| SCR-MON-02 | Purchase options | /mon/purchase-options | public | Localized Store prices, pending/cancel | PENDING |
| SCR-MON-03 | Manage/restore | /mon/manage-restore | public | Restore, expiry and offline handling | PENDING |

## Support (4 views) — P21; F25

| View ID | View / sheet | Proposed route | Privacy class | Acceptance | Status |
| --- | --- | --- | --- | --- | --- |
| SCR-SUP-01 | Help center | /sup/help-center | public | Bundled offline instructions | PENDING |
| SCR-SUP-02 | FAQ and troubleshooting | /sup/faq-and-troubleshooting | public | Backup/key-loss and limitations | PENDING |
| SCR-SUP-03 | About and licenses | /sup/about-and-licenses | public | Version, licenses, acknowledgements | PENDING |
| SCR-SUP-04 | Privacy policy and terms | /sup/privacy-policy-and-terms | public | Versioned accurate local disclosures | PENDING |

## Navigation contracts
Today, Planner, Add (sheet/action), Insights and Life remain the root shell. Onboarding/privacy/recovery and mandatory vault auth are guarded outside the normal shell; validate route parameters and back behavior. Do not render content while authorization is unresolved. Proposed paths above are not existing route names.
