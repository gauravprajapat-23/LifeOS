# LifeOS defect register

Planning snapshot: 17 December 2026 (IST) | Branch: `development/lifeos-foundation` | [Source commit](https://github.com/gauravprajapat-23/LifeOS/commit/c1c0148880dbfa04cd55a87febd7ea9bd7ebbd2e).

No verified production app defect report exists in the pinned evidence; there is no Android APK. The entries below are observed tooling failures, not fabricated customer bugs. B-04/B-05 are blockers rather than bug reports; link them instead of duplicating them. IDs DEF-xxx are supplemental planning IDs, not GitHub issue IDs. Severity: Critical = data loss/security/launch blocker, High = essential workflow broken, Medium = recoverable degradation, Low = cosmetic. Severity is proposed for triage; actual status reflects documented scope.
| ID | Observed symptom | Reproduction | Resolution / retest evidence | Status |
| --- | --- | --- | --- | --- |
| DEF-001 | Gradle plugin dependency unresolved | flutter build apk --debug --no-pub; stale JVM proxy | Corrected local JVM proxy and CA; official HTTPS 200; gradlew help success; B-01 | RESOLVED (configuration scope) |
| DEF-002 | Gradle requires JAVA_COMPILER; javac absent | Build after proxy fix with JRE-only runtime | Verified full Temurin 21.0.13.1+2; bootstrap JRE-only regression; B-01 | RESOLVED (compiler scope) |
| DEF-003 | Analyzer NoSuchMethodError _Resource.provider | build_runner 2.17.1 + analyzer 14.8.0 | Pinned 14.7.0; successful codegen and clean analyzer | RESOLVED (host codegen) |
| DEF-004 | Dart native SQLite download TLS failure | Host test native-assets hook download | Verified genuine binary with trusted CA/checksum; host tests pass; Android binaries staged | RESOLVED (artifact acquisition only) |
| DEF-005 | Widget test hangs in fake-async with real IO | Initial host startup widget fixture | Lazy DB and preference override; separate real Riverpod/Drift test; 32/32 pass | RESOLVED (host test fixture) |

## Intake workflow
1. Use synthetic data, record precise reproducible steps and expected vs actual; triage privacy/security issues privately.
2. Link feature/QA ID, commit, build variant, device/API, frequency, logs with redaction and screenshot if safe.
3. Assign owner and severity, mark OPEN → IN_PROGRESS → FIXED → VERIFIED or REOPENED. No real data in attachments. Verify original repro and affected regression before closing.
4. Critical/high security, data loss or launch blockers stop release. A failed acceptance test is not a verified feature.

| New ID | Task/QA | Title | Severity | Device / commit | Repro steps | Expected / actual | Owner | Status | Fix SHA / retest |
|---|---|---|---|---|---|---|---|---|---|
| — | — | — | — | — | — | — | TBD | — | — |
