# LifeOS Android release checklist

P00-09 • Source: [LifeOS PRD](LifeOS_PRD.md) and [development tracker](DEVELOPMENT_TRACKER.md), P19–P21 / QA-19–28.

Status: preparation template only. All checkboxes are open. No AAB, signing configuration, store submission, physical QA, policy validation or approval has occurred merely by writing this checklist. Product owner retains publication authority.

## 1. Scope and release candidate (P20/P21)

- [ ] Confirm product name/trademark review, app ID/application label, target market, approved prices and release scope. Proposed name/pricing in PRD are not validated market facts.
- [ ] All mandatory requirement IDs through F25 and supporting tracker acceptance gates VERIFIED with evidence; dependency-spanning integrations included.
- [ ] No placeholder screens, fake stats, dead actions or limits preventing free users from accessing, exporting or recovering personal data.
- [ ] Offline-first behavior verified on Android, including no required account/backend/paid API and no core failure on ad or purchase/network loss.
- [ ] Confirm versionName/versionCode scheme; identify exact candidate commit, lockfile, Flutter/Dart/Android tools, SDK levels and build instructions. Record changelog.
- [ ] Re-check repository workflows and authorization restrictions; no CI, deployment or publishing unless separately authorized.

## 2. Local build and signing (P21-01/02; QA-26)

- [ ] Validate supported stable toolchain and package/plugin compatibility; local formatting, analyzer, tests and integration checks recorded.
- [ ] Use stable owner-controlled Android application ID; verify package namespace, version code, app label, manifest, signing and ABI configuration.
- [ ] Owner securely configures upload/release keystore and signing credentials outside repository, documents backup/recovery, certificate identity/fingerprint, access and rotation. No secret in commits/logs/screenshots. Verify correct certificate for updates.
- [ ] Release build fails clearly when signing requirements are absent; never silently use a debug key in production.
- [ ] Run local `flutter build appbundle --release` with approved signing setup; record command/build result, actual AAB output path, SHA-256, manifest/app metadata and signing verification. Record failed/not-run results rather than implying an AAB exists.
- [ ] Inspect release artifact for test ad/product configuration, debug flags, development endpoints, bundled secrets and unnecessary permissions/assets.
- [ ] Verify release-variant installation and core workflow on supported physical Android devices using an authorized distribution/test method; capture device and build identity.
- [ ] Archive release AAB and evidence in approved storage; do not commit APK/AAB/build artifacts to source control.

## 3. Privacy, security and recovery (P19; F19/F18; QA-08/09/16/17/18/27)

- [ ] Threat model, key storage/lifecycle, authenticated encryption and integrity audit completed; key invalidation/wrong PIN/password/tamper cases retested.
- [ ] Locked diary/vault, screenshot and recents protections, no sensitive plaintext in logs/search/notifications/widget exports/SDK flows; validate protected-screen limits on supported Android.
- [ ] Local database migrations preserve data; failed/interrupted migrations and file operations recover without silent deletion.
- [ ] Portable encrypted backups round-trip and restore transactionally; wrong password, corruption, unsupported schema, low storage and interruption leave valid original data.
- [ ] Android platform backup/data extraction rules exclude sensitive unencrypted data and keys as required; verify on supported OS, not just manifest inspection.
- [ ] Users can export/delete their data independently of subscription and exercise explicit sharing; explain uninstall/device loss and recovery limits.
- [ ] Audit dependencies and SDK integrations/permissions; no unresolved critical/high-severity security defects, no secrets or real user data in repo.
- [ ] Collect documented security review and regression evidence, residual risk and product owner acceptance where appropriate. No unsupported security claims.

## 4. Physical QA, accessibility and performance (P18–P20)

- [ ] Complete QA-01–QA-28 in the test plan with actual runner/device versions, logs/steps, expected/actual outcomes and candidate commit.
- [ ] Physical tests: fresh install, restart/process death/reboot, airplane mode, date/time-zone and DST transitions, permission denial/revocation, scheduler delivery, native launcher widget behavior, file import/share, backup/restore and low-resource conditions.
- [ ] Core module and end-to-end regressions pass; chart/statistics match actual records; score/insight semantics and insufficient-data states reviewed.
- [ ] Review every applicable screen state in light/dark/AMOLED, English/Hindi, narrow phone/tablet/landscape, keyboard and large text; verify TalkBack and contrast, chart alternatives, gesture alternatives.
- [ ] Run startup, DB reads, dashboard, scroll/frame time, memory, battery and download measurements for target devices; 100,000 transaction and 10,000 task stress tests; compare to PRD targets and document exceptions. No unmeasured performance claims.
- [ ] No unresolved defects that would expose personal data, lose data, prevent core use or violate release gates.

## 5. Monetization and store compliance (P17/P21-05)

- [ ] Owner approves prices and Play product IDs; actual price/interval/refund and subscription terms read from billing storefront where appropriate.
- [ ] Configure production ad IDs only for authorized release build; development uses test ads. User consent flows verified; inappropriate/consent-blocked placements absent. Ad failure never interrupts core.
- [ ] License-testing checks for purchase initiation, pending/cancel/failure, acknowledgement, restore, revocation/refund behavior, offline entitlements and expired cache. Review limitations of backend-free verification and fraud risk before release.
- [ ] Review actual shipped SDKs/network requests; private user records never passed to advertising/analytics. Pro and free access rules verified.
- [ ] Recheck current official Google Play policies near planned submission date: target API, Android App Bundle/signing, Play Billing version/requirements, subscriptions, advertising and consent, permissions/Health Connect if implemented, device compatibility, developer verification, testing/rollout requirements and content rating.
- [ ] Record official source URLs, review date, applicable policy, requirement and evidence/owner in tracker. This checklist intentionally makes no assertion about the current policy versions or account eligibility.
- [ ] Verify app permissions/data disclosures against the final artifact, all included SDKs and optional integrations; resolve any policy findings before submission.

## 6. Store assets, legal and support (P21-03/04; F25)

- [ ] Final adaptive launcher icon and splash with all required density/theme assets; branding/name approved.
- [ ] Store icon, feature graphic, representative phone screenshots and tablet screenshots where applicable. Use current official asset requirements; capture implemented screens with synthetic data, not fabricated metrics or prototype features.
- [ ] Short/long descriptions, localization and release notes match actual features, free/Pro access and offline limits; no medical claims, guaranteed revenue/success or undocumented security/benchmark claims.
- [ ] Privacy policy and terms approved based on actual storage, encryption/recovery limits, SDK data access, ad consent, purchases, permission use, export/deletion and support. Publish through an owner-approved channel; add valid in-app and store links.
- [ ] Google Play Data Safety disclosures, sensitive permission declarations, ads declaration, content rating, target audience, app access instructions and contact/support fields completed from actual app behavior.
- [ ] Help and recovery guidance available offline; provide support contact and accurate instructions for restoring purchase/backup without exposing private data.

## 7. Final authorization and possible rollout (P21-06)

- [ ] Candidate reviewed with product owner; all required gates passed, residual limitations disclosed and review evidence linked to exact immutable commit and AAB checksums.
- [ ] Obtain explicit authorization for any upload/internal test track, rollout or publication, including intended track and artifact.
- [ ] After authorization only, follow applicable Play Console steps, confirm account/release readiness, then monitor authorized release status and issues.
- [ ] Maintain rollback/incident plan: halt rollout if severe regression, avoid destructive data migration, prepare safe corrective version and support user recovery.
- [ ] Record actual store actions/status; distinguish submission, review and approval. Do not claim approval without store evidence.

## Evidence sign-off (fill when executed)

| Gate | Responsible party | Evidence / commit / artifact | Status |
|---|---|---|---|
| Product acceptance | Product owner | Not recorded | PENDING |
| Build & signing | Release engineer / owner | Not recorded | PENDING |
| Security/privacy | Security reviewer | Not recorded | PENDING |
| Regression & physical QA | QA | Not recorded | PENDING |
| Performance/accessibility | Engineering / QA | Not recorded | PENDING |
| Billing, ads & policy | Product / QA | Not recorded | PENDING |
| Store/legal & explicit authorization | Product owner | Not recorded | PENDING |

Release readiness and submission are separate decisions. Failing, blocked or unexecuted checks are not completed checks.
