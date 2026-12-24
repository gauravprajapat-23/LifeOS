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

## Host tooling follow-up — 24 December 2026 (IST)

The following are independent synthetic host repros against `development/lifeos-app` at `7847fafe0f90ef566bc9b9c28affd276b8815eba`, not reports from a production installation.

| ID | Observed symptom | Reproduction | Resolution / retest evidence | Status |
| --- | --- | --- | --- | --- |
| DEF-006 | ADB decode failure escapes guarded acceptance runner as a traceback | Synthetic undecodable output at each of six preflight commands, with and without preflight-only | Return BLOCKED (exit 2); all 12 variants pass and no Flutter or install command starts | RESOLVED (host fixture) |
| DEF-007 | Generated shell permission check misses SDK-M permission alias | Synthetic release manifest with `uses-permission-sdk-m` | Reject all permission-tag variants before writing; all three fixtures pass | RESOLVED (host fixture) |
| DEF-008 | Fixed setup footer overflows at 320×240, 2.5× text | Actual isolated widget baseline: vertical overflow of 320 px | Inline scrollable status/actions on compact viewport, normal sticky footer retained; two widget cases pass, all three actions tapped | RESOLVED (isolated host widget; device pending) |

No real emulator, APK, private record, Keystore, restart or release result is implied. P01B-08 remains open; native evidence must still be supplied by the owner under the documented acceptance workflow.


All 54 Python tooling tests passed on the candidate source. DEF-008 was verified with the exact screen and material_ui 1.14.0 in an isolated Flutter host harness, not a complete LifeOS build.


### Next host verification — 24 December 2026 (IST)

Baseline: \`6f6491b5c6c19a14ee8d6f93a2b2efcde3a7a050\`, development branch. No live app or personal data used.

| ID | Observed symptom | Reproduction and correction | Status |
| --- | --- | --- | --- |
| DEF-009 | Regenerated Android shell inherits Flutter debug signing for release; changed or injected signing templates can evade review | Synthetic default release configuration retained debug signing, an unknown release configuration was accepted, and an unexpected overlay Gradle file overwrote the reviewed configuration. Only the known default template is transformed to unsigned release; different release blocks or overlay files reject generation. Also verified transformation of the installed Flutter 3.50.4 Kotlin template text. | RESOLVED (host fixtures and template text; no APK) |
| DEF-010 | Missing native or backup overlay source is accepted until later generation/build failure | Four synthetic omissions reached Flutter invocation; candidate rejects them before Flutter. Required seed now mirrors the already tracked source-only AndroidPrivateAuthenticator adapter; no permission or channel registration changed. | RESOLVED (host fixtures) |
| DEF-011 | New numeric Habit target can exceed the maximum value accepted by new observations, so an at-least habit can never be completed | Synthetic atLeast and atMost max+1 encoding was accepted in baseline; both now reject invalid input. Exact maximum round-trips and previously valid large target payloads remain readable, without rewriting history. | RESOLVED (isolated source codec; Habit route remains gated) |

All 57 Python tooling checks and all 6 focused Flutter codec cases passed. The latter used the exact production codec and domain files in an isolated package harness, not a complete LifeOS Flutter build. The supported exact new target/observation maximum remains 9,007,199,254,740,991; the decoder and existing observations are not migrated or clamped. P01B native proofs remain pending, no release signing or personal-data features enabled.
