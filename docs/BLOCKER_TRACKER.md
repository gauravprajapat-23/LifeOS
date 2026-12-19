# LifeOS blocker and decisions register

Planning snapshot: 17 December 2026 (IST) | Branch: `development/lifeos-foundation` | [Source commit](https://github.com/gauravprajapat-23/LifeOS/commit/c1c0148880dbfa04cd55a87febd7ea9bd7ebbd2e).

Original B/D identifiers are preserved. Current critical path on `development/lifeos-app`: rebuild the exact candidate and verify its packaged manifest, then run B-05 native acceptance on fresh disposable emulators before P01B-08 or P02. The old SDK/license failure remains relevant to a new environment without the licensed tools, but it did not prevent the owner's Windows build at `3fcc927`. B-02 still prevents public release.
| ID | Issue | Resolution / owner in source | Status |
| --- | --- | --- | --- |
| D-01 | Name, pricing, score weights and screen count provisional | Product owner validation | OPEN |
| D-02 | No custom backend weakens entitlement verification | Review risk before P17 release | OPEN |
| D-03 | Physical devices and toolchain not yet verified | Establish baseline in P00/P01 | OPEN |
| D-04 | Dashboard and widget/backup integration spans phases | Verify source modules first; keep integration rows pending without blocking foundational phase work | OPEN |
| B-01 | Stale JVM proxy blocked Gradle; system Java lacked compiler | Correct local proxy/CA, `gradlew help` success; verified full Temurin 21.0.13.1+2 JDK and javac; remaining license/device constraints B-04/B-05 | RESOLVED |
| B-02 | Working name overlaps existing marketplace titles; trademark clearance and final namespace not established | Owner reviews brand and namespace before release; preliminary evidence in docs/FOUNDATION_DECISIONS.md | BLOCKED |
| D-05 | Master prompt moves initialization to P00 and replaces tracker status vocabulary | Treat native shell initialization as P00 prerequisite; P01 remains accountable for framework/database and verified build; statuses updated | RESOLVED |
| D-06 | Direct Git TLS error; repository connector accessible | Use Git data API and a dedicated branch, no forced update or CI | RESOLVED |
| D-07 | Owner requests P01 source despite unresolved P00 tooling | Implement source and host tests, retain P00/P01 phase gates; do not enable personal features or claim native verification | RESOLVED |
| B-03 | Missing native shell, lockfile and generated Drift source | Actual Flutter create, dependency resolution and Drift codegen succeeded; generated files committed | RESOLVED |
| B-04 | Earlier cloud build blocked by missing licensed SDK Platform 35/CMake | The owner built and opened the APK at `3fcc927` on Windows. Rebuild the exact candidate on the licensed owner machine; the current cloud still lacks the Android toolchain | OWNER BUILD EVIDENCED AT `3fcc927`; CANDIDATE BUILD PENDING |
| B-05 | No fresh disposable emulator is available in the cloud | Run the guarded integration suite on emulator A, the normal candidate launcher/restart on emulator B, and isolated key-loss acceptance per the [runbook](P01B_ANDROID_ACCEPTANCE.md) | BLOCKED |

## Actionable blocker follow-up

| Blocker | Responsible role (proposed) | Next action | Closure evidence | Due |
|---|---|---|---|---|
| B-04 | Product owner + Android lead | On the already licensed owner machine, verify SDK inventory and build a fresh standard debug APK from the candidate. If a different environment requires SDK terms, the owner reviews/accepts them and installs the components normally | Exact candidate SHA, build exit 0, APK SHA-256 and SDK inventory | Before P01B-03 |
| B-05 | QA + Android lead | Provide fresh booted disposable emulators, select each serial explicitly and follow the runbook. Do not clear an existing installation | Per-case native/SQLite/Keystore evidence, manifest result for the exact APK, normal launcher restart and isolated key-loss evidence | Before P01B-08 |
| B-02 | Product owner | Review product name/trademark and namespace; choose final identity before permanent store registration | Owner/legal clearance and approved final package ID | Before P21 release |
| D-01 | Product owner | Review provisional prices, weights, names and 103 views | Explicit decision record; PRD amendment if changed | Before affected features |
| D-02 | Product owner + billing reviewer | Accept backend-free fraud/revocation risks or authorize architecture change | Signed decision and entitlement acceptance tests | Before P17 release |
| D-03 | Android lead | Evidence for actual physical devices and build toolchain | Device matrix and acceptance logs | Before P19/P20 |
| D-04 | Engineering lead | Verify source modules first; core P06 milestone separate from complete cards; early scoped backup slice | Dependency review with individual integration rows verified only after upstream gates | Before integration acceptance |

B-01 and B-03 are resolved within the configuration/generation scope; do not reopen unless regression evidence exists. No licenses accepted, SDK gate bypassed, APK created or genuine data modified in this documentation turn. No implied approvals.

## Decision log template
| Decision ID | Proposal/options | Scope + impacted tasks | Approver | Decision date | Rationale / evidence | Status |
|---|---|---|---|---|---|---|
| — | — | — | TBD | — | — | OPEN |
