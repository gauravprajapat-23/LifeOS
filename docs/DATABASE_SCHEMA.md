# LifeOS actual database schema and migration register

Planning snapshot: 17 December 2026 (IST) | Branch: `development/lifeos-foundation` | [Source commit](https://github.com/gauravprajapat-23/LifeOS/commit/c1c0148880dbfa04cd55a87febd7ea9bd7ebbd2e).

## Canonical v1 schema

Source: [schema_v1.drift](https://github.com/gauravprajapat-23/LifeOS/blob/c1c0148880dbfa04cd55a87febd7ea9bd7ebbd2e/lib/core/database/schema_v1.drift), blob 97ed216b494557c9adee590f79601a8b68927877. This is an inventory of the actual SQL source, parsed via Python SQLite for documentation; it is not new app QA. 36 tables (32 PRD entities plus task/habit revision history, accepted mutations and file-operation journal) and 16 explicit indexes. Host verification was recorded in P01; Android and future migrations are not verified. SQL BLOB constraints do not prove encryption or authorization. Structural metadata (IDs, date keys, relationships) has residual privacy exposure. Finance values, journal content, vault names and wellness records are protected payloads, not plaintext columns.

## `schema_migrations`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| version | INTEGER | Yes | — | 1 |
| applied_at_ms | INTEGER | Yes | — | — |

## `user_preferences`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | INTEGER | Yes | — | 1 |
| theme | TEXT | Yes | — | — |
| locale | TEXT | Yes | — | — |
| onboarding | TEXT | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

## `enabled_modules`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| module_key | TEXT | Yes | — | 1 |
| enabled | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Indexes / unique keys: sqlite_autoindex_enabled_modules_1 (module_key; unique).

## `task_categories`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Indexes / unique keys: sqlite_autoindex_task_categories_1 (id; unique).

## `tasks`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| category_id | TEXT | No (see constraints) | — | — |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Foreign keys (same FK group = composite):

| FK group | Column | Target | On delete | On update |
| --- | --- | --- | --- | --- |
| 0 | category_id | task_categories.id | SET NULL | NO ACTION |

Indexes / unique keys: tasks_category_idx (category_id; nonunique); sqlite_autoindex_tasks_1 (id; unique).

## `subtasks`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| task_id | TEXT | Yes | — | — |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Foreign keys (same FK group = composite):

| FK group | Column | Target | On delete | On update |
| --- | --- | --- | --- | --- |
| 0 | task_id | tasks.id | CASCADE | NO ACTION |

Indexes / unique keys: subtasks_task_idx (task_id; nonunique); sqlite_autoindex_subtasks_1 (id; unique).

## `task_schedule_revisions`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| task_id | TEXT | Yes | — | — |
| revision | INTEGER | Yes | — | — |
| effective_local_date | TEXT | Yes | — | — |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Foreign keys (same FK group = composite):

| FK group | Column | Target | On delete | On update |
| --- | --- | --- | --- | --- |
| 0 | task_id | tasks.id | CASCADE | NO ACTION |

Indexes / unique keys: sqlite_autoindex_task_schedule_revisions_3 (task_id, id; unique); sqlite_autoindex_task_schedule_revisions_2 (task_id, revision; unique); sqlite_autoindex_task_schedule_revisions_1 (id; unique).

## `task_occurrences`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| task_id | TEXT | Yes | — | — |
| schedule_revision_id | TEXT | Yes | — | — |
| occurrence_key | TEXT | Yes | — | — |
| local_date | TEXT | Yes | — | — |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Foreign keys (same FK group = composite):

| FK group | Column | Target | On delete | On update |
| --- | --- | --- | --- | --- |
| 0 | task_id | task_schedule_revisions.task_id | RESTRICT | NO ACTION |
| 0 | schedule_revision_id | task_schedule_revisions.id | RESTRICT | NO ACTION |
| 1 | task_id | tasks.id | CASCADE | NO ACTION |

Indexes / unique keys: task_occurrences_revision_idx (task_id, schedule_revision_id; nonunique); task_occurrences_date_idx (local_date; nonunique); sqlite_autoindex_task_occurrences_2 (task_id, occurrence_key; unique); sqlite_autoindex_task_occurrences_1 (id; unique).

## `habits`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Indexes / unique keys: sqlite_autoindex_habits_1 (id; unique).

## `habit_schedule_revisions`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| habit_id | TEXT | Yes | — | — |
| revision | INTEGER | Yes | — | — |
| effective_local_date | TEXT | Yes | — | — |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Foreign keys (same FK group = composite):

| FK group | Column | Target | On delete | On update |
| --- | --- | --- | --- | --- |
| 0 | habit_id | habits.id | CASCADE | NO ACTION |

Indexes / unique keys: sqlite_autoindex_habit_schedule_revisions_3 (habit_id, id; unique); sqlite_autoindex_habit_schedule_revisions_2 (habit_id, revision; unique); sqlite_autoindex_habit_schedule_revisions_1 (id; unique).

## `habit_logs`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| habit_id | TEXT | Yes | — | — |
| schedule_revision_id | TEXT | Yes | — | — |
| local_date | TEXT | Yes | — | — |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Foreign keys (same FK group = composite):

| FK group | Column | Target | On delete | On update |
| --- | --- | --- | --- | --- |
| 0 | habit_id | habit_schedule_revisions.habit_id | RESTRICT | NO ACTION |
| 0 | schedule_revision_id | habit_schedule_revisions.id | RESTRICT | NO ACTION |
| 1 | habit_id | habits.id | CASCADE | NO ACTION |

Indexes / unique keys: habit_logs_revision_idx (habit_id, schedule_revision_id; nonunique); habit_logs_date_idx (local_date; nonunique); sqlite_autoindex_habit_logs_2 (habit_id, local_date; unique); sqlite_autoindex_habit_logs_1 (id; unique).

## `journal_entries`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Indexes / unique keys: sqlite_autoindex_journal_entries_1 (id; unique).

## `journal_attachments`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| journal_entry_id | TEXT | Yes | — | — |
| object_id | TEXT | Yes | — | — |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Foreign keys (same FK group = composite):

| FK group | Column | Target | On delete | On update |
| --- | --- | --- | --- | --- |
| 0 | journal_entry_id | journal_entries.id | RESTRICT | NO ACTION |

Indexes / unique keys: journal_attachments_entry_idx (journal_entry_id; nonunique); sqlite_autoindex_journal_attachments_2 (object_id; unique); sqlite_autoindex_journal_attachments_1 (id; unique).

## `mood_logs`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| journal_entry_id | TEXT | No (see constraints) | — | — |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Foreign keys (same FK group = composite):

| FK group | Column | Target | On delete | On update |
| --- | --- | --- | --- | --- |
| 0 | journal_entry_id | journal_entries.id | SET NULL | NO ACTION |

Indexes / unique keys: mood_logs_entry_idx (journal_entry_id; nonunique); sqlite_autoindex_mood_logs_1 (id; unique).

## `financial_accounts`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Indexes / unique keys: sqlite_autoindex_financial_accounts_1 (id; unique).

## `transaction_categories`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Indexes / unique keys: sqlite_autoindex_transaction_categories_1 (id; unique).

## `recurring_transactions`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| account_id | TEXT | Yes | — | — |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Foreign keys (same FK group = composite):

| FK group | Column | Target | On delete | On update |
| --- | --- | --- | --- | --- |
| 0 | account_id | financial_accounts.id | RESTRICT | NO ACTION |

Indexes / unique keys: recurring_transactions_account_idx (account_id; nonunique); sqlite_autoindex_recurring_transactions_2 (account_id, id; unique); sqlite_autoindex_recurring_transactions_1 (id; unique).

## `transactions`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| account_id | TEXT | Yes | — | — |
| transfer_account_id | TEXT | No (see constraints) | — | — |
| category_id | TEXT | No (see constraints) | — | — |
| recurring_id | TEXT | No (see constraints) | — | — |
| occurrence_key | TEXT | No (see constraints) | — | — |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Foreign keys (same FK group = composite):

| FK group | Column | Target | On delete | On update |
| --- | --- | --- | --- | --- |
| 0 | account_id | recurring_transactions.account_id | RESTRICT | NO ACTION |
| 0 | recurring_id | recurring_transactions.id | RESTRICT | NO ACTION |
| 1 | category_id | transaction_categories.id | SET NULL | NO ACTION |
| 2 | transfer_account_id | financial_accounts.id | RESTRICT | NO ACTION |
| 3 | account_id | financial_accounts.id | RESTRICT | NO ACTION |

Indexes / unique keys: transactions_category_idx (category_id; nonunique); transactions_transfer_account_idx (transfer_account_id; nonunique); transactions_account_idx (account_id; nonunique); sqlite_autoindex_transactions_2 (recurring_id, occurrence_key; unique); sqlite_autoindex_transactions_1 (id; unique).

## `budgets`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| category_id | TEXT | No (see constraints) | — | — |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Foreign keys (same FK group = composite):

| FK group | Column | Target | On delete | On update |
| --- | --- | --- | --- | --- |
| 0 | category_id | transaction_categories.id | RESTRICT | NO ACTION |

Indexes / unique keys: budgets_category_idx (category_id; nonunique); sqlite_autoindex_budgets_1 (id; unique).

## `goals`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Indexes / unique keys: sqlite_autoindex_goals_1 (id; unique).

## `goal_milestones`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| goal_id | TEXT | Yes | — | — |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Foreign keys (same FK group = composite):

| FK group | Column | Target | On delete | On update |
| --- | --- | --- | --- | --- |
| 0 | goal_id | goals.id | CASCADE | NO ACTION |

Indexes / unique keys: goal_milestones_goal_idx (goal_id; nonunique); sqlite_autoindex_goal_milestones_1 (id; unique).

## `goal_logs`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| goal_id | TEXT | Yes | — | — |
| source_action_key | TEXT | Yes | — | — |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Foreign keys (same FK group = composite):

| FK group | Column | Target | On delete | On update |
| --- | --- | --- | --- | --- |
| 0 | goal_id | goals.id | CASCADE | NO ACTION |

Indexes / unique keys: sqlite_autoindex_goal_logs_2 (goal_id, source_action_key; unique); sqlite_autoindex_goal_logs_1 (id; unique).

## `important_events`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Indexes / unique keys: sqlite_autoindex_important_events_1 (id; unique).

## `vault_documents`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| object_id | TEXT | Yes | — | — |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Indexes / unique keys: sqlite_autoindex_vault_documents_2 (object_id; unique); sqlite_autoindex_vault_documents_1 (id; unique).

## `water_logs`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Indexes / unique keys: sqlite_autoindex_water_logs_1 (id; unique).

## `sleep_logs`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Indexes / unique keys: sqlite_autoindex_sleep_logs_1 (id; unique).

## `life_score_snapshots`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| snapshot_key | TEXT | Yes | — | — |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Indexes / unique keys: sqlite_autoindex_life_score_snapshots_2 (snapshot_key; unique); sqlite_autoindex_life_score_snapshots_1 (id; unique).

## `insight_records`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| insight_key | TEXT | Yes | — | — |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Indexes / unique keys: sqlite_autoindex_insight_records_2 (insight_key; unique); sqlite_autoindex_insight_records_1 (id; unique).

## `achievements`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| award_key | TEXT | Yes | — | — |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Indexes / unique keys: sqlite_autoindex_achievements_2 (award_key; unique); sqlite_autoindex_achievements_1 (id; unique).

## `reminders`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| notification_id | INTEGER | Yes | — | — |
| next_fire_at_ms | INTEGER | No (see constraints) | — | — |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Indexes / unique keys: reminders_fire_time_idx (next_fire_at_ms; nonunique); sqlite_autoindex_reminders_2 (notification_id; unique); sqlite_autoindex_reminders_1 (id; unique).

## `recap_snapshots`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| recap_key | TEXT | Yes | — | — |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Indexes / unique keys: sqlite_autoindex_recap_snapshots_2 (recap_key; unique); sqlite_autoindex_recap_snapshots_1 (id; unique).

## `widget_settings`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| host_widget_id | INTEGER | Yes | — | — |
| private_preview | INTEGER | Yes | 1 | — |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Indexes / unique keys: sqlite_autoindex_widget_settings_2 (host_widget_id; unique); sqlite_autoindex_widget_settings_1 (id; unique).

## `premium_entitlements`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| product_id | TEXT | Yes | — | — |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Indexes / unique keys: sqlite_autoindex_premium_entitlements_2 (product_id; unique); sqlite_autoindex_premium_entitlements_1 (id; unique).

## `backup_history`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Indexes / unique keys: sqlite_autoindex_backup_history_1 (id; unique).

## `accepted_mutations`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| action_id | TEXT | Yes | — | 1 |
| accepted_at_ms | INTEGER | Yes | — | — |

Indexes / unique keys: sqlite_autoindex_accepted_mutations_1 (action_id; unique).

## `file_operations`

| Column | SQL type | NOT NULL | Default | PK position |
| --- | --- | --- | --- | --- |
| id | TEXT | Yes | — | 1 |
| object_id | TEXT | Yes | — | — |
| encrypted_payload | BLOB | Yes | — | — |
| created_at_ms | INTEGER | Yes | — | — |
| updated_at_ms | INTEGER | Yes | — | — |

Indexes / unique keys: file_operations_object_idx (object_id; nonunique); sqlite_autoindex_file_operations_1 (id; unique).

## Explicit indexes

| Index | Table | SQL |
| --- | --- | --- |
| tasks_category_idx | tasks | CREATE INDEX tasks_category_idx ON tasks(category_id) |
| subtasks_task_idx | subtasks | CREATE INDEX subtasks_task_idx ON subtasks(task_id) |
| task_occurrences_date_idx | task_occurrences | CREATE INDEX task_occurrences_date_idx ON task_occurrences(local_date) |
| task_occurrences_revision_idx | task_occurrences | CREATE INDEX task_occurrences_revision_idx ON task_occurrences(task_id, schedule_revision_id) |
| habit_logs_date_idx | habit_logs | CREATE INDEX habit_logs_date_idx ON habit_logs(local_date) |
| habit_logs_revision_idx | habit_logs | CREATE INDEX habit_logs_revision_idx ON habit_logs(habit_id, schedule_revision_id) |
| journal_attachments_entry_idx | journal_attachments | CREATE INDEX journal_attachments_entry_idx ON journal_attachments(journal_entry_id) |
| mood_logs_entry_idx | mood_logs | CREATE INDEX mood_logs_entry_idx ON mood_logs(journal_entry_id) |
| recurring_transactions_account_idx | recurring_transactions | CREATE INDEX recurring_transactions_account_idx ON recurring_transactions(account_id) |
| transactions_account_idx | transactions | CREATE INDEX transactions_account_idx ON transactions(account_id) |
| transactions_transfer_account_idx | transactions | CREATE INDEX transactions_transfer_account_idx ON transactions(transfer_account_id) |
| transactions_category_idx | transactions | CREATE INDEX transactions_category_idx ON transactions(category_id) |
| budgets_category_idx | budgets | CREATE INDEX budgets_category_idx ON budgets(category_id) |
| goal_milestones_goal_idx | goal_milestones | CREATE INDEX goal_milestones_goal_idx ON goal_milestones(goal_id) |
| reminders_fire_time_idx | reminders | CREATE INDEX reminders_fire_time_idx ON reminders(next_fire_at_ms) |
| file_operations_object_idx | file_operations | CREATE INDEX file_operations_object_idx ON file_operations(object_id) |

## SQL source (verbatim)

```sql
-- LifeOS schema v1 (P01-05/06). This is the canonical DDL: Drift codegen
-- consumes it, and host SQLite tests execute it unchanged. Never edit an
-- already-shipped migration fixture; add a new version and migration instead.
-- Metadata here is the minimum needed for relationships and operational
-- scheduling. All user-authored and sensitive values belong in authenticated,
-- versioned ciphertext envelopes, not in plaintext fields. BLOB checks enforce
-- non-empty storage, NOT encryption validity. Sensitive repositories remain
-- gated until the independently verified encryption and authorization layer.
CREATE TABLE schema_migrations (
    version INTEGER NOT NULL PRIMARY KEY CHECK (version > 0),
    applied_at_ms INTEGER NOT NULL
);

CREATE TABLE user_preferences (
    id INTEGER NOT NULL PRIMARY KEY CHECK (id = 1),
    theme TEXT NOT NULL CHECK (theme IN ('system', 'light', 'dark', 'amoled')),
    locale TEXT NOT NULL CHECK (locale IN ('system', 'en', 'hi')),
    onboarding TEXT NOT NULL CHECK (onboarding IN ('notStarted', 'inProgress', 'completed', 'skipped')),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
);

CREATE TABLE enabled_modules (
    module_key TEXT NOT NULL PRIMARY KEY CHECK (module_key IN ('planner', 'habits', 'diary', 'mood', 'finance', 'goals', 'events', 'vault', 'water', 'sleep', 'lifeScore', 'insights', 'recap')),
    enabled INTEGER NOT NULL CHECK (enabled IN (0, 1)),
    updated_at_ms INTEGER NOT NULL
);

CREATE TABLE task_categories (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
);

CREATE TABLE tasks (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    category_id TEXT REFERENCES task_categories(id) ON DELETE SET NULL,
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
);

CREATE INDEX tasks_category_idx ON tasks(category_id);

CREATE TABLE subtasks (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    task_id TEXT NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
);

CREATE INDEX subtasks_task_idx ON subtasks(task_id);

CREATE TABLE task_schedule_revisions (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    task_id TEXT NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
    revision INTEGER NOT NULL CHECK (revision > 0),
    effective_local_date TEXT NOT NULL CHECK (length(effective_local_date) = 10),
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    UNIQUE (task_id, revision),
    UNIQUE (task_id, id)
);

CREATE TABLE task_occurrences (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    task_id TEXT NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
    schedule_revision_id TEXT NOT NULL,
    occurrence_key TEXT NOT NULL CHECK (length(occurrence_key) BETWEEN 1 AND 128),
    local_date TEXT NOT NULL CHECK (length(local_date) = 10),
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    UNIQUE (task_id, occurrence_key),
    FOREIGN KEY (task_id, schedule_revision_id) REFERENCES task_schedule_revisions(task_id, id) ON DELETE RESTRICT
);

CREATE INDEX task_occurrences_date_idx ON task_occurrences(local_date);
CREATE INDEX task_occurrences_revision_idx ON task_occurrences(task_id, schedule_revision_id);

CREATE TABLE habits (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
);

CREATE TABLE habit_schedule_revisions (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    habit_id TEXT NOT NULL REFERENCES habits(id) ON DELETE CASCADE,
    revision INTEGER NOT NULL CHECK (revision > 0),
    effective_local_date TEXT NOT NULL CHECK (length(effective_local_date) = 10),
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    UNIQUE (habit_id, revision),
    UNIQUE (habit_id, id)
);

CREATE TABLE habit_logs (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    habit_id TEXT NOT NULL REFERENCES habits(id) ON DELETE CASCADE,
    schedule_revision_id TEXT NOT NULL,
    local_date TEXT NOT NULL CHECK (length(local_date) = 10),
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    UNIQUE (habit_id, local_date),
    FOREIGN KEY (habit_id, schedule_revision_id) REFERENCES habit_schedule_revisions(habit_id, id) ON DELETE RESTRICT
);

CREATE INDEX habit_logs_date_idx ON habit_logs(local_date);
CREATE INDEX habit_logs_revision_idx ON habit_logs(habit_id, schedule_revision_id);

CREATE TABLE journal_entries (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
);

CREATE TABLE journal_attachments (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    journal_entry_id TEXT NOT NULL REFERENCES journal_entries(id) ON DELETE RESTRICT,
    object_id TEXT NOT NULL UNIQUE CHECK (length(object_id) BETWEEN 1 AND 128),
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
);

CREATE INDEX journal_attachments_entry_idx ON journal_attachments(journal_entry_id);

CREATE TABLE mood_logs (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    journal_entry_id TEXT REFERENCES journal_entries(id) ON DELETE SET NULL,
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
);

CREATE INDEX mood_logs_entry_idx ON mood_logs(journal_entry_id);

CREATE TABLE financial_accounts (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
);

CREATE TABLE transaction_categories (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
);

CREATE TABLE recurring_transactions (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    account_id TEXT NOT NULL REFERENCES financial_accounts(id) ON DELETE RESTRICT,
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    UNIQUE (account_id, id)
);

CREATE INDEX recurring_transactions_account_idx ON recurring_transactions(account_id);

-- Transfers are represented by a single record with both account links, not
-- independently deletable legs. A validated finance repository must interpret
-- amounts as integer minor units inside the protected payload, enforce currency
-- and transfer invariants and commit balances/reports atomically.
CREATE TABLE transactions (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    account_id TEXT NOT NULL REFERENCES financial_accounts(id) ON DELETE RESTRICT,
    transfer_account_id TEXT REFERENCES financial_accounts(id) ON DELETE RESTRICT,
    category_id TEXT REFERENCES transaction_categories(id) ON DELETE SET NULL,
    recurring_id TEXT,
    occurrence_key TEXT,
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    CHECK (transfer_account_id IS NULL OR transfer_account_id <> account_id),
    CHECK ((recurring_id IS NULL AND occurrence_key IS NULL) OR
           (recurring_id IS NOT NULL AND occurrence_key IS NOT NULL AND length(occurrence_key) BETWEEN 1 AND 128)),
    UNIQUE (recurring_id, occurrence_key),
    FOREIGN KEY (account_id, recurring_id) REFERENCES recurring_transactions(account_id, id) ON DELETE RESTRICT
);

CREATE INDEX transactions_account_idx ON transactions(account_id);
CREATE INDEX transactions_transfer_account_idx ON transactions(transfer_account_id);
CREATE INDEX transactions_category_idx ON transactions(category_id);

CREATE TABLE budgets (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    category_id TEXT REFERENCES transaction_categories(id) ON DELETE RESTRICT,
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
);

CREATE INDEX budgets_category_idx ON budgets(category_id);

CREATE TABLE goals (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
);

CREATE TABLE goal_milestones (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    goal_id TEXT NOT NULL REFERENCES goals(id) ON DELETE CASCADE,
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
);

CREATE INDEX goal_milestones_goal_idx ON goal_milestones(goal_id);

CREATE TABLE goal_logs (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    goal_id TEXT NOT NULL REFERENCES goals(id) ON DELETE CASCADE,
    source_action_key TEXT NOT NULL CHECK (length(source_action_key) BETWEEN 1 AND 128),
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    UNIQUE (goal_id, source_action_key)
);

CREATE TABLE important_events (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
);

CREATE TABLE vault_documents (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    object_id TEXT NOT NULL UNIQUE CHECK (length(object_id) BETWEEN 1 AND 128),
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
);

CREATE TABLE water_logs (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
);

CREATE TABLE sleep_logs (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
);

CREATE TABLE life_score_snapshots (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    snapshot_key TEXT NOT NULL UNIQUE CHECK (length(snapshot_key) BETWEEN 1 AND 128),
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
);

CREATE TABLE insight_records (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    insight_key TEXT NOT NULL UNIQUE CHECK (length(insight_key) BETWEEN 1 AND 128),
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
);

CREATE TABLE achievements (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    award_key TEXT NOT NULL UNIQUE CHECK (length(award_key) BETWEEN 1 AND 128),
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
);

-- OS notification scheduler metadata is minimal; protected reminder content and
-- rules are encrypted. The owning repository reconciles schedules after writes.
CREATE TABLE reminders (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    notification_id INTEGER NOT NULL UNIQUE CHECK (notification_id BETWEEN 1 AND 2147483647),
    next_fire_at_ms INTEGER,
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
);

CREATE INDEX reminders_fire_time_idx ON reminders(next_fire_at_ms);

CREATE TABLE recap_snapshots (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    recap_key TEXT NOT NULL UNIQUE CHECK (length(recap_key) BETWEEN 1 AND 128),
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
);

CREATE TABLE widget_settings (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    host_widget_id INTEGER NOT NULL UNIQUE CHECK (host_widget_id >= 0),
    private_preview INTEGER NOT NULL DEFAULT 1 CHECK (private_preview IN (0, 1)),
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
);

CREATE TABLE premium_entitlements (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    product_id TEXT NOT NULL UNIQUE CHECK (length(product_id) BETWEEN 1 AND 128),
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
);

CREATE TABLE backup_history (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
);

-- Stable opaque action IDs are persisted in the same transaction as each
-- supported mutation to prevent duplicate notification/widget actions.
CREATE TABLE accepted_mutations (
    action_id TEXT NOT NULL PRIMARY KEY CHECK (length(action_id) BETWEEN 1 AND 128),
    accepted_at_ms INTEGER NOT NULL
);

-- Protected staged-file operations must remain durable until reconciled.
-- No plaintext filenames, private paths, MIME details or contents.
CREATE TABLE file_operations (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 128),
    object_id TEXT NOT NULL CHECK (length(object_id) BETWEEN 1 AND 128),
    encrypted_payload BLOB NOT NULL CHECK (typeof(encrypted_payload) = 'blob' AND length(encrypted_payload) > 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
);

CREATE INDEX file_operations_object_idx ON file_operations(object_id);

```

## Database integration and migration rules


`schema_v1.drift` is the canonical v1 SQL. It defines all 32 PRD entities, with task/habit schedule revision history plus accepted mutation and staged-file journals (36 total tables). Preserve v1 as an immutable migration fixture once released. Drift generates Dart table metadata and data classes from this source; do not hand-write generated files.

## Setup and API

After Flutter and the resolved compatible package set are available, run from the repository root:

```sh
flutter pub get
dart run build_runner build --delete-conflicting-outputs
dart format lib/core/database lib/core/domain test/core/database test/core/domain
flutter analyze
flutter test test/core/database test/core/domain
```

`app_database.g.dart` is generated by Drift; it was not generated in the current environment. The app's pubspec supplies Drift/native SQLite runtime, Drift compiler/build_runner, path and path_provider. Native SQLite packaged with the resolved sqlite3 runtime must be checked on Android. No plaintext private records, fake activity or other private feature adapters are created by opening the database.

Use `final db = await LifeOsDatabase.open(); await db.ready();` to open and validate on an app-owned support path in a background isolate. An explicit File override is only for controlled tests/staging. Retain exactly one live app database and `await db.close()` before replacing it. If opening fails, preserve the source; no automatic deletion or reset.

`DriftPreferencesRepository(db)` implements the pure-Dart `PreferencesRepository` port for enum-constrained locale/theme/onboarding and module flags. Defaults do not create synthetic records. Saves replace an entire preference snapshot in one transaction; caller serialization prevents stale read-modify-write updates. Subscribe to committed preference changes via `watch()`. All other repository adapters must be feature-specific and implement authorization, validation and correct encrypted payload serialization. No general decrypted-data or generic ciphertext-write repository is exposed.

## Metadata and constraints

Opaque record IDs, timestamps, explicit foreign references, operational schedule dates/keys and notification IDs are structural metadata; their residual disclosure risk requires further security review. Encrypted payload columns are BLOB (nonempty enforced; cryptographic validity cannot be established by SQL). Finance amounts and currency codes, journal/mood content, personal event/vault names, wellness values, goals and derived data are kept inside protected payloads, not SQL plaintext. Financial application code must use integer minor units, enforce currency policy, and include transfers in balances but exclude them from income/expense. Transfers have both account references in a single record; recurrence IDs must match their originating account. Cross-module mutation keys must be opaque, not user names or raw date/description concatenations.

All protected operations remain unavailable until real encryption/key lifecycle, authorization, recovery and feature integration have been verified. Do not insert placeholder payloads in production. Host/Dart tests use synthetic BLOB markers solely to exercise schema constraints.

## Migrations and safe opening

- v1 clean creation and the migration-ledger insert run together in a Drift transaction; any unversioned store with existing app schema objects is rejected. Foreign keys are enabled on the NativeDatabase connection and checked again before external consumers can query it.
- Only v1 exists. Unknown nonzero versions (including downgrade) are refused, not reset. Future upgrades must add explicit transactional incremental migrations with preserved fixture schemas and reviewed tests. Prohibit silent `DROP`/recreate fallbacks.
- Startup verifies migration ledger, presence of expected tables, SQLite quick check and foreign-key integrity. These checks are not cryptographic authentication or proof an adversary cannot change schema metadata. Profile on target devices and improve integrity handling without removing necessary safeguards.
- Recurrence/habit revision links are composite (the revision must belong to the record owner); occurrence and log identifiers are unique per logical source. Restrict deletion of revisions referenced by history and deletion of attached-file owners until controlled file cleanup. Delete related task/habit records and revisions in explicit transactional order where required by FK restrictions. Do not silently discard history during edit/revision.
- Sensitive file import/delete/restore must additionally use authenticated staging and file-operation reconciliation; SQL transactions alone do not atomically commit filesystem changes.

## Verification boundary

`python3 -m unittest discover -s tests -p 'test_database_schema.py' -v` exercises the exact SQL source against host SQLite without Flutter. It verifies referential and uniqueness constraints, payload storage type, transactions and reopening. This is not a Drift-generation, Android or cryptographic test. Dart tests cover opening, preferences reactivity/rollback, FK behavior and unsupported-version preservation; run them only after generated code and dependencies exist. Native runtime, generated DDL equivalence, migration APIs, Flutter analysis and Android compilation remain unverified until their actual commands run.

## Snapshot reconciliation
Generated Drift code and dependency resolution subsequently succeeded per P01 verification. The database README above is preserved historical source; follow the later tracker and P01B evidence for actual status. Only v1 exists. For v2+, preserve shipped snapshots, deterministic migration paths, synthetic fixtures, integrity/FK checks and rollback; never destructive fallback. One DB service and one migration owner, no direct widget SQL.
