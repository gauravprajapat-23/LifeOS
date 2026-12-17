# LifeOS Architecture

**Status:** LOS-P00 proposed architecture; source baseline: `LifeOS_PRD.md` v1.0 and `DEVELOPMENT_TRACKER.md`. This document specifies implementation contracts, not evidence that functionality exists. Package versions, application ID, platform compatibility, physical-device coverage and production-readiness remain unverified until recorded in the tracker.

## 1. Architectural decisions

| Area | Decision / implementation constraint |
|---|---|
| Deployment | Flutter/Dart, Android-first; keep non-platform business logic portable to future iOS implementations. |
| Data ownership | Device-local SQLite through Drift; local application-private files for attachments. Never require login, a custom server, cloud storage or Internet for core features. |
| State | Riverpod owns dependency injection, lifecycle and reactive read models; durable domain data is not authoritative in widget or provider memory. |
| Navigation | GoRouter with typed, validated route parameters; shared shell Today, Planner, quick Add action, Insights, Life. Lock-sensitive routes before rendering; deep links cannot bypass authentication. |
| Design | Material 3; English/Hindi resources; light, dark and AMOLED palettes; adaptive phone/tablet layout and accessibility. `DESIGN_SYSTEM.md` governs tokens and behavior. |
| Services | Local notifications, optional integrations, permission checks, file selection, crypto/Keystore, billing and ads behind narrow interfaces. Android-specific adapters must stay outside domain logic. |
| Security | Authenticated encryption of sensitive records/files, key lifecycle, lock state, protected previews, redacted diagnostics and portable recovery are foundational requirements; see `SECURITY_REQUIREMENTS.md`. |
| Monetization | Separate SDK adapter and entitlement service; core repositories cannot depend on ads, Play Billing or an Internet check. Entitlements never restrict access to existing data, recovery or essential security. |
| Test evidence | Each task requires executable tests for applicable behavior and data integrity, static analysis, and actual platform evidence when a plugin or native service is involved. |

## 2. Source layout and boundaries

```text
lib/
  app/
    bootstrap/             # database lifecycle, composition root, startup states
    configuration/         # environment-independent app configuration
    navigation/            # shell, route guards, deep link handling
  core/
    database/              # Drift connections, DAOs, migrations and transactions
    security/              # crypto/key-provider ports, lock controller, secure files
    notifications/         # reminder ports and reconciliation
    storage/               # app-private paths, atomic writes and staging
    errors/                # typed failures and error mapping
    validation/            # reusable input validation
    utilities/             # clocks, date/timezone and ID primitives
    localization/          # ARB resources and supported locales
    theme/                 # shared Material themes and tokens
    widgets/               # reusable accessibility and recovery components
  shared/
    components/            # reusable UI composition, no feature-specific writes
    models/                # minimal shared value objects and read contracts
    services/              # derived read models and cross-feature orchestration
  features/
    <feature>/
      domain/              # entities, value objects, use-case contracts
      application/         # use cases, commands, providers and read models
      data/                # repository implementations, DAO and platform adapters
      presentation/        # screens, controllers and components
android/                   # Kotlin platform adapters and native widgets
assets/                    # app-owned assets; no real personal data
integration_test/          # whole-app workflows and platform tests
test/                      # domain, persistence, migration and widget tests
docs/                      # ADRs, evidence, schemas and implementation notes
```

Feature names: `onboarding`, `dashboard`, `planner`, `habits`, `diary`, `mood`, `finance`, `goals`, `events`, `vault`, `water`, `sleep`, `life_score`, `insights`, `home_widgets`, `recap`, `search`, `backup`, `achievements`, `monetization`, `settings`, and `support`.

Dependency direction:

```text
presentation → application → domain (pure Dart)
data implementation → domain + core infrastructure
application → domain ports / shared read contracts
app/bootstrap → all adapters and application providers
core infrastructure → platform or package adapters, never features
```

- Do not import another feature's data implementation or presentation layer. Cross-feature consumption uses documented read ports and application-layer commands. Avoid a global mutable singleton that permits bypassing invariants.
- Keep validated writes in repositories/use cases. A repository returns immutable domain models; Drift row/generated classes never escape its data layer. Use Riverpod providers for read subscriptions and command progress, not as a replacement database.
- Root bootstrap must distinguish uninitialized, opening/upgrading, locked, recoverable error, and ready. Open exactly one coordinated database service. Never silently delete/recreate the database after open/migration problems. On app termination or notification/widget entry, reconcile pending durable commands safely; do not rely on process uptime.
- Scope bootstrap and composition tests to synthetic fixtures; inject clocks, IDs, paths, database and platform ports. Logging maps failures to redacted codes rather than raw SQL, private content, file paths or user input.

## 3. Module contracts

Contract names below describe capabilities, not yet-final Dart interfaces. Repository transactions own consistency and validation; read contracts expose only fields the consumer requires. Cross-feature dependencies consume committed data or a transaction-aware orchestration path.

| PRD module / source phase | Owns / write boundary | Read or event contract and constraints |
|---|---|---|
| F01 Today / P06 | Dashboard preferences, card order, check-ins | Reactive summaries from planner, habits and enabled source modules; hide unavailable cards, never synthesize metrics. Quick-add invokes source commands. |
| F02 Planner / P04 | Tasks, subtasks, categories, occurrences, edits and completions | Day/week/month projections, due/overdue filtering, occurrence changes; reminder intents. Idempotent occurrence generation; recurrence version preserved historically. |
| F03 Habits / P05 | Habits, schedule revisions, logs, archive/pause/rest days | Scheduled-day participation and completion; streak and history read models. Rests are neutral, schedule revisions do not rewrite historical meaning. |
| F04 Diary/mood / P07 | Entries, rich content, attachments, mood logs | Authorized local search and descriptive date-bounded trends; private content encrypted and excluded from logs, ad adapters and locked global search. |
| F05 Finance / P08 | Accounts, categories, budgets, transactions, recurring instances and receipt references | Integer minor-unit balances and grouped totals per currency. Transfer links atomically balance source/destination legs and are excluded from income/expense. No implicit exchange rates. |
| F06 Goals / P09 | Goals, milestones, logs and linked record references | Progress per goal, with stable source event identifiers to deduplicate linked activity; archive preserves history. |
| F07 Events / P09 | Important dates, annual recurrence policy, gift/note records | Upcoming date and reminder schedules; February 29 behavior is explicit per recurrence. Contacts imported only on opt-in. |
| F08 Vault / P10 | Document metadata, encrypted attachments, import/share/delete lifecycle | Authenticated session-gated metadata/search/preview; expiry reminders expose no sensitive detail by default. No ad SDK interactions inside the vault. |
| F09 Water / P11 | User-defined target/bottle sizes, amounts and log mutations | Totals from integer millilitre logs; explicit display conversion, undo idempotent, date-based history. |
| F10 Sleep / P11 | Manual/imported start/end instants, local timezone metadata, quality, goals and naps | Duration from actual instants; midnight, DST and timezone handling; optional Health Connect uses informed permission and deduplication, never assumes medical conclusions. |
| F11 Life score / P12 | Versioned weights and snapshots | Bounded 0–100 component contract with recorded/incomplete/unavailable/disabled distinctions; score is weighted average of applicable recorded values and separate coverage. No available data → unavailable score. |
| F12 Native widgets / P14 | Per-widget theme, privacy and size configuration | Minimal derived snapshots; Android write actions dispatch stable request IDs into the same repositories. No direct native SQL or uncoordinated parallel writer. |
| F13 Recap / P15 | Snapshot period and share/export preferences | Real date-bounded source totals, no fabricated charts; user-approved fields only in exports; previews generated locally. |
| F14 Insights / P13 | Deterministic rule configuration, dismissal and records | Versioned rules, sample thresholds, time ranges, calculations; suppress insufficient/missing data; no causal or medical claims. |
| F15 Onboarding / P03 | Progress, selected modules, initial preferences | Persist skip/resume/first success; first activity uses the destination repository, not a duplicate onboarding data model. |
| F16 Search / P06 + integrations | Search query orchestration, no independent plaintext corpus | Enabled/unlocked repository search; pagination and redacted errors; never cache locked results or expose hidden sensitive metadata. |
| F17 Notifications / P04 + integrations | Reminder preferences and durable schedule records | Stable OS notification identifiers, cancel/reschedule, reboot/timezone reconciliation, permission and quiet-hours handling. |
| F18 Backup / P16; foundation P01 | Backup history, orchestration and reviewed import/export contract | Consistent authenticated export and validated staging restore, all essential recovery free; exclusive database/file ownership transition during restore. |
| F19 Security / P01 + audit P19 | Keystore lifecycle, crypto ports, sensitive sessions | Authenticated encryption and lock guards; typed unavailable/corrupt errors; invalidate key material and private read models at lock. |
| F20 Settings / P03 + integrations | Persisted theme/locale/module/permission preferences | Reactive configuration and permission education; disabled modules remain stored and do not contribute to score. |
| F21 Monetization / P17 | Purchase processing, verified-as-possible entitlement cache, consent and ad frequency | SDK errors isolated; no permanent entitlement from mutable local preference. Offline known state and expiry are explicitly distinguished. |
| F22 Achievements / P05 + integrations | Stable award definitions and earned event keys | Awards derived from actual durable source records exactly once, never from hardcoded milestones. |
| F23 Accessibility/localization / P18 | Localization resources and shared semantics patterns | English/Hindi labels; logical focus/text scaling, response to locale, direction and theme; device verification. |
| F24 Diagnostics/performance / P19 | Redacted diagnostics and benchmark harness | Local health/error codes and aggregate timings only, no sensitive values. Any external sharing requires user action and review. |
| F25 Help/legal / P21 | Versioned bundled help and links | Offline help, accurate dependency/SDK privacy disclosure and explicit external actions; no core dependency on opening links. |

### Time, arithmetic and event conventions

- Store unique stable record IDs, creation/update instants and relevant local date + IANA timezone/rule metadata. Do not derive historical local dates by applying a user's new timezone to old entries. Timezone and clock changes are input events that trigger reminder reconciliation. Prefer domain types (`LocalDate`, `UtcInstant`, schedule revision) over ad hoc strings at interfaces.
- Store currency code and integer minor units, with range checks and no floating-point money arithmetic. Amount precision depends on currency configuration; cross-currency reports remain separate without an explicitly supplied conversion. Transfer pair creation and deletion are atomic.
- Generate recurring occurrences with a unique constraint using stable schedule identity and intended occurrence date/time key; edits create a revision or explicit exceptions, not duplicate historical completions. Widget, notification and other deferred commands carry idempotency IDs; persist accepted IDs together with mutations.
- Life score defaults per PRD: tasks 25%, habits 25%, sleep 15%, water 10%, goals 10%, financial check-in 10%, reflection 5%. Normalize over enabled applicable recorded components only. Keep coverage visible, separate from score; finance measures check-in, not wealth; no interpretation of personal worth. Version weights, component rules and snapshots.
- Domain rules should be deterministic, isolated and testable using injected time, timezone data, explicit units, typed validation and synthetic fixtures. Rebuild reactive summaries on committed changes, not on arbitrary timers or fake data.

## 4. Dependency and phase graph

The tracker is authoritative for detailed feature rows and phase gates. This graph distinguishes dependency ordering from cross-phase integrations; it does not authorize marking dependent work verified early.

```mermaid
flowchart TD
    P00["P00 Scope / foundation"] --> P01["P01 Data, bootstrap, security ports"]
    P01 --> P02["P02 Design system"]
    P02 --> P03["P03 Onboarding / navigation"]
    P03 --> P04["P04 Planner / reminders"]
    P03 --> P05["P05 Habits"]
    P03 --> P07["P07 Diary / mood"]
    P03 --> P08["P08 Finance"]
    P03 --> P10["P10 Vault"]
    P03 --> P11["P11 Water / sleep"]
    P04 --> P06["P06 Dashboard / search"]
    P05 --> P06
    P04 --> P09["P09 Goals / dates"]
    P05 --> P09
    P08 --> P09
    P06 --> P12["P12 Life score"]
    P07 --> P12
    P08 --> P12
    P09 --> P12
    P11 --> P12
    P12 --> P13["P13 Insights"]
    P06 --> P14["P14 Widgets"]
    P09 --> P14
    P11 --> P14
    P12 --> P14
    P13 --> P15["P15 Recap"]
    P15 --> P16["P16 Portable backup / export"]
    P10 --> P16
    P06 --> P17["P17 Monetization"]
    P16 --> P18["P18 Localization / accessibility audit"]
    P14 --> P18
    P17 --> P18
    P18 --> P19["P19 Security / performance audit"]
    P19 --> P20["P20 Regression"]
    P20 --> P21["P21 Release preparation"]
```

The P01 security and backup contracts are hard prerequisites for private record implementations. Dashboard widgets, search adapters, recap and insight read models may integrate additional cards only when real source repositories exist; F01/F08/F09/F10 integration rows stay pending until their dependency gates pass. Localization and accessibility are required in each UI batch; P18 is a cross-module verification gate, not the first time translations or semantics are considered. Parallel work after P03 may include independent feature/domain tests; migration ownership, database code generation, shared contracts and conflicting paths must be serialized.

## 5. Data and migration plan

### Storage ownership

| Domain owner | Proposed PRD table family |
|---|---|
| Settings/onboarding | `user_preferences`, `enabled_modules` |
| Planner/reminders | `tasks`, `subtasks`, `task_occurrences`, `task_categories`, `reminders` |
| Habits | `habits`, `habit_logs` plus schedule revision/rest-day representation |
| Diary/mood | `journal_entries`, `journal_attachments`, `mood_logs` |
| Finance | `financial_accounts`, `transactions`, `transaction_categories`, `budgets`, `recurring_transactions` |
| Goals/events | `goals`, `goal_milestones`, `goal_logs`, `important_events` |
| Vault | `vault_documents` plus secure file references |
| Water/sleep | `water_logs`, `sleep_logs` |
| Score/insights/achievements/recap | `life_score_snapshots`, `insight_records`, `achievements`, `recap_snapshots` |
| Widgets/monetization/backup | `widget_settings`, `premium_entitlements`, `backup_history` |
| Core | `schema_migrations` and, where needed, idempotency/recovery journals |

P01 will implement the reviewed initial schema (not by placing unverified SQL into an app binary). New entities such as schedule revisions, mutation journals or attachment staging metadata must be introduced through tracked schema changes with rationale. Do not store decrypted sensitive payloads or private plaintext full-text indexes in SQLite; keep only the reviewed minimum structural metadata necessary for integrity and indexing. Encryption coverage for identifiers, dates, relationships and financial values requires threat review; no performance shortcut may disclose protected content. Derived insights/caches receive the same classification as their sources.

### Database lifecycle

1. Store database and encrypted attachment objects under app-private paths. Enable SQLite foreign keys on every connection and validate constraints and referential integrity on startup/restore. Select and measure appropriate journal/synchronous modes on supported devices; backup must account for WAL and must never copy a live inconsistent database file.
2. Set monotonic Drift `schemaVersion`; keep immutable migration fixtures from every shipped version in test resources and generate reviewable schema snapshots. `schema_migrations` records successfully applied steps and format versions; SQLite/schema version remains the authoritative version and must agree with migrated state.
3. Define migrations as deterministic incremental `n → n+1` steps. Preserve IDs and relationships, backfill with documented defaults, introduce new unique/index constraints only after validation of existing values. Execute compatible changes transactionally before exposing repositories; use verified staging for cross-file transformations or operations incompatible with transactional DDL.
4. Never use destructive fallbacks. On unexpected/newer schema, integrity/authentication failure, low storage or interrupted migration, return a recoverable state and preserve the original. Keep a supported previous restorable data generation until validation and atomic activation succeed. Record safe failure code, not private record content.
5. Test clean install and every supported upgrade path with realistic synthetic historical fixtures, duplicate IDs, invalid foreign keys/values, transaction rollback, low storage/interruption, and migration rerun safety. Check record count, logical equivalence, links, encrypted data authentication and schema/integrity checks. Never ship a new schema version without verified migration results.
6. If attachments and SQLite metadata change together, stage authenticated file writes first, persist an operation journal with logical database updates, then complete atomic activation/cleanup with restart reconciliation. A failed deletion or import must not silently discard existing records or leave accessible plaintext.

### Query and performance rules

- Add indexes for foreign keys, stable identity, date filtering and other measured queries only when metadata classification allows. Bound queries and page lists; avoid loading 100,000 transactions at startup. Use cancellable/background processing for expensive computations and bulk file/crypto operations; never render on an unbounded stream.
- Use synthetic benchmarks (100,000 transactions, 10,000 tasks per PRD), assert value equivalence and measure cold/warm startup, query and dashboard latency, frame/memory and release size on defined physical-device classes. PRD targets remain proposed until measured. Keep benchmark scripts, dataset generation and device configuration reproducible.

## 6. Native platform services and offline failure modes

- Local notification adapter: write desired schedule durably, then reconcile OS schedules. Denial must not prevent record creation. Request permissions just in time and explain limitations; stable IDs, quiet hours, cancellation, reboot and time zone changes each have tests. Do not promise exact alarms where Android settings/policies disallow them.
- Widgets: Kotlin/Glance reads a privacy-filtered durable snapshot produced from the same data contracts. P14 must verify actual background command transport, single-writer coordination, locked-device behavior and process restart; if unsafe/unavailable, do not expose mutation actions until verified.
- External integrations: device calendar, contacts, camera/SAF and Health Connect are optional adapters. Declined/revoked permission leaves local core data accessible. Reject malformed external input and distinguish origin and idempotent import IDs.
- Ads and billing: adapters depend on a minimal consent/ad placement or purchase metadata interface. Never supply journal, financial, vault, wellness, task, or personalized user content to SDKs. Loss of network, cancellation, pending/expired entitlement or SDK error cannot block core navigation, backup or data access.

## 7. Build, dependencies and review controls

- Select Flutter stable, bundled Dart, Android SDK/Gradle/AGP/Kotlin versions as one tested compatibility set; Flutter generates the Android wrapper initially. Record `flutter --version`, `flutter doctor -v`, `java -version`, Gradle wrapper and SDK metadata, `flutter pub get` and `pubspec.lock`. Treat all versions as pending until tooling is actually run; no guessed lockfile.
- Candidate dependencies: Drift + supported SQLite runtime, `flutter_riverpod`, `go_router`, Flutter localization and maintained typed platform/notification/storage/security packages. Final selections need upstream maintenance/license/security/platform review, resolution in the actual toolchain, committed lockfile and tested plugin behavior. Keep package adapters narrow; avoid unnecessary libraries or conflicting native SDKs.
- No unattended CI workflows, no force-push or merge into main, no deployment and no Play submission. Work in an isolated development branch and record scope, changed paths, reproducible commands/outputs, blockers and commit references in `DEVELOPMENT_TRACKER.md`.
- On P01 exit, actual local formatting, analysis, unit/widget/integration, debug build and migration/key lifecycle tests must be recorded; required unavailable tooling blocks verification. Require owner approval where the tracker says approval is a gate. A reviewable architecture document is not evidence that any security, persistence, UI or release feature operates.
