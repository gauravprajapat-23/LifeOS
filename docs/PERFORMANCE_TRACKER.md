# LifeOS performance and capacity tracker

Planning snapshot: 17 December 2026 (IST) | Branch: `development/lifeos-foundation` | [Source commit](https://github.com/gauravprajapat-23/LifeOS/commit/c1c0148880dbfa04cd55a87febd7ea9bd7ebbd2e).

All budgets below are PRD targets, not measured results. The source reports clean host analysis and tests, but no actual APK or device benchmark; all performance gates NOT RUN. P19-03/04 and QA-24 require physical-device evidence using a stable release/profile build; debug timings do not justify shipping performance claims.

| Metric | Target | Measurement plan | Actual | Status |
|---|---|---|---|---|
| Cold startup | <2 s | Force-stop, normal process launch to first usable frame, synthetic populated and fresh store; measure 10+ runs, median/p95 | — | NOT RUN |
| Warm startup | <1 s | Resume from background, same dataset, record first interactive frame | — | NOT RUN |
| Frame rendering | 60 FPS | Profile scroll/animations on target 60Hz device; frame build/raster duration and jank proportion | — | NOT RUN |
| Common DB reads | <100 ms | Warm/cold query traces for paginated task, finance, habit and dashboard queries; p50/p95 | — | NOT RUN |
| Dashboard | <500 ms after initialization | Time from DB ready to stable real cards with mixed module dataset | — | NOT RUN |
| Ordinary memory | <200 MB | Observe RSS/PSS (report methodology separately) after idle and core journey; profile peak on import/backup | — | NOT RUN |
| Download | <60 MB | Estimate device-specific compressed delivery size from signed AAB with bundletool/Play report when authorized; report APK separately | — | NOT RUN |
| Crash-free sessions | 99.8% aspirational | Defined sample/window using opt-in privacy-preserving or authorized aggregate data; no false global metric from local tests | — | NOT RUN |
| Finance stress | 100,000 transactions | Deterministic synthetic minor-unit ledger, currencies/transfers; compare exact totals; query/scroll/restore latency | — | NOT RUN |
| Planner stress | 10,000 tasks | Deterministic dates, recurring revisions, completed/overdue; compare counts, paged list and scheduling | — | NOT RUN |

## Proposed hardware/OS matrix
Record actual model, chipset, RAM, OS API, build mode, refresh rate, storage/free space, battery/temperature and dataset hash. Classes: low-memory Android phone (min supported API 24 from current generated template, compatibility unverified), mid-range current Android phone, modern high-refresh phone, and tablet. Emulator can supplement integration but not replace physical timing. Test 320 logical-px compact and landscape/tablet. Actual devices TBD.

## Method
- Record candidate SHA, locked dependencies and fixture seed. Use synthetic non-sensitive data, offline baseline; exclude network ads/billing from core timings and separately assess SDK startup impact.
- Collect repeated measurements after controlled idle, cold/warm process conditions; report distributions, not cherry-picked fastest run. Keep profiling and storage procedures documented.
- Validate correct output before timing. Check pagination, indexes, bounded streams, background KDF/crypto/import, encrypted file streaming and cancellation. Do not remove integrity or security checks to hit budgets.
- Simulate low storage, process death and memory pressure during DB writes/import/restore, check original data integrity after restart. Include backup resource caps and error UX.
- Compare to baseline and re-run all affected gates after fix. Any target miss needs a tracked issue and measured mitigation/explicit review.

## Measurement history
| Metric ID | Commit | Device/API | Build | Dataset | Runs | p50/p95 or metric | Target | Result | Evidence | Owner |
|---|---|---|---|---|---|---|---|---|---|---|
| — | — | — | — | — | — | — | — | NOT RUN | — | TBD |
