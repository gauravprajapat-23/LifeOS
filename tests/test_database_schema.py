"""Host SQLite tests for the exact canonical Drift SQL source.

These tests do NOT exercise generated Dart, Drift's migration runner, Android,
authenticated encryption or real private data. Payloads are synthetic markers.
"""
from pathlib import Path
import sqlite3
import tempfile
import unittest


SCHEMA = (
    Path(__file__).resolve().parents[1]
    / "lib/core/database/schema_v1.drift"
).read_text(encoding="utf-8")
SYNTHETIC = b"synthetic-test-envelope"
PRD_TABLES = {
    "user_preferences", "enabled_modules", "tasks", "subtasks",
    "task_occurrences", "task_categories", "habits", "habit_logs",
    "journal_entries", "journal_attachments", "mood_logs",
    "financial_accounts", "transactions", "transaction_categories", "budgets",
    "recurring_transactions", "goals", "goal_milestones", "goal_logs",
    "important_events", "vault_documents", "water_logs", "sleep_logs",
    "life_score_snapshots", "insight_records", "achievements", "reminders",
    "recap_snapshots", "widget_settings", "premium_entitlements",
    "backup_history", "schema_migrations",
}


def connection(path=":memory:"):
    db = sqlite3.connect(path)
    db.execute("PRAGMA foreign_keys = ON")
    return db


def insert_payload(db, table, identity, **metadata):
    fields = {"id": identity, "encrypted_payload": SYNTHETIC,
              "created_at_ms": 1000, "updated_at_ms": 1000, **metadata}
    db.execute(
        f"INSERT INTO {table} ({','.join(fields)}) "
        f"VALUES ({','.join('?' for _ in fields)})",
        list(fields.values()),
    )


class SchemaTest(unittest.TestCase):
    def setUp(self):
        self.db = connection()
        self.db.executescript(SCHEMA)
        self.addCleanup(self.db.close)

    def test_schema_covers_prd_entities_and_integrity(self):
        tables = {row[0] for row in self.db.execute(
            "SELECT name FROM sqlite_master WHERE type = 'table'"
        )}
        self.assertTrue(PRD_TABLES <= tables)
        self.assertEqual(self.db.execute("PRAGMA quick_check").fetchall(), [("ok",)])
        self.assertEqual(self.db.execute("PRAGMA foreign_key_check").fetchall(), [])
        self.assertEqual(self.db.execute("PRAGMA foreign_keys").fetchone(), (1,))
        indexes = {row[0] for row in self.db.execute(
            "SELECT name FROM sqlite_master WHERE type = 'index'"
        )}
        self.assertTrue({"task_occurrences_date_idx", "habit_logs_date_idx",
                         "transactions_account_idx", "reminders_fire_time_idx"} <= indexes)

    def test_payloads_reject_plaintext_empty_and_null(self):
        for value in ("private text", b"", None):
            with self.subTest(value_type=type(value).__name__):
                with self.assertRaises(sqlite3.IntegrityError):
                    self.db.execute(
                        "INSERT INTO journal_entries VALUES (?, ?, ?, ?)",
                        ("synthetic-id", value, 1, 1),
                    )
        insert_payload(self.db, "journal_entries", "valid")
        self.assertEqual(self.db.execute(
            "SELECT typeof(encrypted_payload) FROM journal_entries"
        ).fetchone(), ("blob",))

    def test_preferences_validation(self):
        self.db.execute("INSERT INTO user_preferences VALUES (1,'dark','hi','completed',1,1)")
        for row in ((2, "dark", "hi", "completed", 1, 1),
                    (1, "invalid", "hi", "completed", 1, 1)):
            with self.assertRaises(sqlite3.IntegrityError):
                self.db.execute("INSERT INTO user_preferences VALUES (?, ?, ?, ?, ?, ?)", row)
        for key, enabled in (("unknown", 1), ("habits", 2)):
            with self.assertRaises(sqlite3.IntegrityError):
                self.db.execute("INSERT INTO enabled_modules VALUES (?, ?, ?)", (key, enabled, 1))

    def test_preference_change_rolls_back_on_partial_failure(self):
        self.db.execute("INSERT INTO user_preferences VALUES (1,'dark','hi','completed',1,1)")
        self.db.execute("INSERT INTO enabled_modules VALUES ('planner',1,1)")
        self.db.commit()
        with self.assertRaises(sqlite3.IntegrityError), self.db:
            self.db.execute("UPDATE user_preferences SET theme='light' WHERE id=1")
            self.db.execute("DELETE FROM enabled_modules")
            self.db.execute("INSERT INTO enabled_modules VALUES ('planner',2,2)")
        self.assertEqual(self.db.execute("SELECT theme FROM user_preferences").fetchone(), ("dark",))
        self.assertEqual(self.db.execute("SELECT enabled FROM enabled_modules").fetchone(), (1,))

    def test_occurrence_idempotency_and_revision_ownership(self):
        for key in ("task-a", "task-b"):
            insert_payload(self.db, "tasks", key)
            insert_payload(self.db, "task_schedule_revisions", key+"-revision",
                           task_id=key, revision=1, effective_local_date="2027-01-01")
        occurrence = dict(task_id="task-a", schedule_revision_id="task-a-revision",
                          occurrence_key="opaque-key", local_date="2027-01-02")
        insert_payload(self.db, "task_occurrences", "first", **occurrence)
        with self.assertRaises(sqlite3.IntegrityError):
            insert_payload(self.db, "task_occurrences", "duplicate", **occurrence)
        with self.assertRaises(sqlite3.IntegrityError):
            insert_payload(self.db, "task_occurrences", "wrong-owner",
                           **{**occurrence, "schedule_revision_id": "task-b-revision",
                              "occurrence_key": "different-key"})
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("DELETE FROM task_schedule_revisions WHERE id='task-a-revision'")

    def test_habit_history_uniqueness_and_revision_ownership(self):
        for key in ("habit-a", "habit-b"):
            insert_payload(self.db, "habits", key)
            insert_payload(self.db, "habit_schedule_revisions", key+"-revision",
                           habit_id=key, revision=1, effective_local_date="2027-01-01")
        metadata = dict(habit_id="habit-a", schedule_revision_id="habit-a-revision",
                        local_date="2027-01-01")
        insert_payload(self.db, "habit_logs", "first", **metadata)
        with self.assertRaises(sqlite3.IntegrityError):
            insert_payload(self.db, "habit_logs", "duplicate", **metadata)
        with self.assertRaises(sqlite3.IntegrityError):
            insert_payload(self.db, "habit_logs", "wrong-owner",
                           **{**metadata, "schedule_revision_id": "habit-b-revision",
                              "local_date": "2027-01-02"})

    def test_foreign_key_and_file_owner_protection(self):
        with self.assertRaises(sqlite3.IntegrityError):
            insert_payload(self.db, "subtasks", "orphan", task_id="missing")
        insert_payload(self.db, "tasks", "parent")
        insert_payload(self.db, "subtasks", "child", task_id="parent")
        self.db.execute("DELETE FROM tasks WHERE id='parent'")
        self.assertEqual(self.db.execute("SELECT count(*) FROM subtasks").fetchone(), (0,))
        insert_payload(self.db, "journal_entries", "entry")
        insert_payload(self.db, "journal_attachments", "attach",
                       journal_entry_id="entry", object_id="opaque-object")
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("DELETE FROM journal_entries WHERE id='entry'")

    def test_finance_link_integrity_and_duplicate_recurring_occurrence(self):
        for key in ("account-a", "account-b"):
            insert_payload(self.db, "financial_accounts", key)
        insert_payload(self.db, "recurring_transactions", "recurring", account_id="account-a")
        insert_payload(self.db, "transactions", "first", account_id="account-a",
                       transfer_account_id="account-b", recurring_id="recurring",
                       occurrence_key="opaque-1")
        for invalid in (
            {"account_id": "account-a", "transfer_account_id": "account-a"},
            {"account_id": "account-a", "transfer_account_id": "missing"},
            {"account_id": "account-a", "recurring_id": "recurring"},
            {"account_id": "account-a", "occurrence_key": "one"},
            {"account_id": "account-a", "recurring_id": "recurring", "occurrence_key": "opaque-1"},
            {"account_id": "account-b", "recurring_id": "recurring", "occurrence_key": "opaque-2"},
        ):
            with self.subTest(invalid=invalid), self.assertRaises(sqlite3.IntegrityError):
                insert_payload(self.db, "transactions", "invalid", **invalid)

    def test_goal_actions_and_accepted_mutations_deduplicated(self):
        insert_payload(self.db, "goals", "goal")
        insert_payload(self.db, "goal_logs", "first", goal_id="goal", source_action_key="opaque")
        with self.assertRaises(sqlite3.IntegrityError):
            insert_payload(self.db, "goal_logs", "duplicate", goal_id="goal", source_action_key="opaque")
        self.db.execute("INSERT INTO accepted_mutations VALUES ('request-id',1)")
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("INSERT INTO accepted_mutations VALUES ('request-id',2)")

    def test_foreign_key_check_detects_preexisting_orphan(self):
        fixture = sqlite3.connect(":memory:")
        try:
            fixture.executescript(SCHEMA)
            insert_payload(fixture, "subtasks", "invalid", task_id="not-present")
            fixture.commit()
            fixture.execute("PRAGMA foreign_keys=ON")
            self.assertTrue(fixture.execute("PRAGMA foreign_key_check").fetchall())
        finally:
            fixture.close()

    def test_disk_reopen_preserves_prior_schema_and_records(self):
        with tempfile.TemporaryDirectory() as directory:
            path = str(Path(directory) / "synthetic.sqlite")
            with connection(path) as disk:
                disk.executescript(SCHEMA)
                disk.execute("PRAGMA user_version=1")
                disk.execute("INSERT INTO schema_migrations VALUES (1,1000)")
                insert_payload(disk, "water_logs", "water-record")
            disk.close()
            reopened = connection(path)
            try:
                self.assertEqual(reopened.execute("PRAGMA user_version").fetchone(), (1,))
                self.assertEqual(reopened.execute("SELECT version FROM schema_migrations").fetchone(), (1,))
                self.assertEqual(reopened.execute(
                    "SELECT encrypted_payload FROM water_logs WHERE id='water-record'"
                ).fetchone(), (SYNTHETIC,))
                self.assertEqual(reopened.execute("PRAGMA foreign_key_check").fetchall(), [])
            finally:
                reopened.close()


if __name__ == "__main__":
    unittest.main()
