# LifeOS blocker and decisions register

Planning snapshot: 17 December 2026 (IST) | Branch: `development/lifeos-foundation` | [Source commit](https://github.com/gauravprajapat-23/LifeOS/commit/c1c0148880dbfa04cd55a87febd7ea9bd7ebbd2e).

Original B/D identifiers and statuses preserved. Current critical path: B-04 → actual debug APK → B-05 → native acceptance → P01B-08 → P02, subject to P00 approval. B-02 prevents public release; no assumptions of legal clearance.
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
| B-04 | SDK Platform 35 required by locked JNI plugin; SDK license not accepted | Owner review and explicit acceptance, install required Android platform and CMake normally, retry debug build | BLOCKED |
| B-05 | ADB has no Android device or emulator; no emulator/system image or KVM available | Run prepared integration suite on fresh disposable emulator and conduct key-loss/restart acceptance | BLOCKED |

## Actionable blocker follow-up

| Blocker | Responsible role (proposed) | Next action | Closure evidence | Due |
|---|---|---|---|---|
| B-04 | Product owner + Android lead | Owner reviews/accepts applicable SDK terms; install SDK Platform 35 and required CMake 3.22.1 normally; rerun doctor and actual build | Accepted licenses recorded locally; APK build exit 0; artifact hash and SDK inventory | Before P01B-03 |
| B-05 | QA + Android lead | Provide fresh disposable booted emulator (not a real user device); select serial explicitly; run prepared acceptance and isolated restart/key-loss tests | ADB inventory, per-case actual native result, logs, device/API, no data reset of real device | Before P01B-08 |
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
