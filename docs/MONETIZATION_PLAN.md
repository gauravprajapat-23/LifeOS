# LifeOS monetization execution plan

Planning snapshot: 17 December 2026 (IST) | Branch: `development/lifeos-foundation` | [Source commit](https://github.com/gauravprajapat-23/LifeOS/commit/c1c0148880dbfa04cd55a87febd7ea9bd7ebbd2e).

## Business model — P17 / F21
Offline-first freemium. Core access, existing records, essential modules, backup/export/delete and security are always free. Pro adds convenience and personalization, not data access. Proposed India price points from PRD (not approved or verified in Store): INR 99 monthly, INR 599 annual, INR 1499 lifetime. Validate localized pricing, tax display, willingness to pay and costs before configuration. No revenue guarantee; no mandatory backend, subscription or account.

| Capability | Free | Pro |
|---|---|---|
| Essential modules and personal records | Full essential workflows | Same data access |
| Secure backup, export, deletion, lock | Free | Same security |
| Themes | Light/dark/AMOLED foundations | Extra customization |
| Widgets and insights | Basic | Advanced customization and reports |
| Recap | Basic | Extra styles and report depth |
| Ads | Only consented eligible placements | Suppressed |
| Account/cloud sync | Not required | Not promised |

## Placement policy and testable caps (proposal)
Ads are disabled until the consent and isolation checks pass. Use test IDs in development. Allow only explicitly reviewed low-sensitivity surfaces (e.g., non-personal optional customization gallery or generic help tab if approved); no ads in diary, vault, finance details, sleep/water data, editing, startup, authentication, recovery, backup/export, permission education or billing. No app-open ads initially. Never pass personal search queries, record IDs, wellness/finance data or derived insights to ad adapters. Prefer native/banner on reviewed surfaces; rewarded customization strictly optional and never necessary for core. Interstitial candidate: at most 1 per 10 minutes and 2 per day, after a natural transition, never back navigation or first session, never forced for saving. These caps need owner and UX review; if safe placement cannot be established, disable ads for that route.

## Billing state machine
Available products queried from Play Billing; show localized Store prices, not hard-coded promises. Pending ≠ access granted. Handle purchase eligible processing, acknowledgement, duplicate callbacks and restore idempotently. Store only reviewed minimum entitlement data in a protected cache; no user-controllable preference grants Pro. Distinguish known active, expired, unknown/offline, pending, canceled and refunded/revoked. Reconcile online when permitted; define offline cache expiry with owner. No entitlement state interferes with core use or recovery. Backend-free verification cannot guarantee fraud detection or immediate revocation; D-02 remains open. Never claim server-verified purchase.

## Work and gates
| Task | Implementation | Verification / status |
|---|---|---|
| P17-01 | Test IDs, isolated consent states | Declined/offline consent never initializes disallowed ad SDK; PENDING |
| P17-02 | Placement allowlist, frequency manager and Pro exclusion | Attempt excluded/rapid/back-navigation ad loads; zero requests; PENDING |
| P17-03 | Billing adapters and restore | Licensed test purchase acknowledged once; pending/refund/cancel stop grant; PENDING |
| P17-04 | Offline entitlement model | Cached state reconciles without core blocking; PENDING |
| P17-05 | Error/revocation scenarios | QA-19 and QA-20 pass on actual platform; PENDING |
| P17-06 | Fraud limitations and owner review | Document approved risk, no unsupported claims; PENDING |

P19 inspects network traffic with synthetic data and consent alternatives. P21 verifies CURRENT official Play Billing, ad/consent and Data Safety requirements against actual SDK configuration; no policy review or store submission performed in this package.

## Product metrics
PRD aspirational onboarding 80%, first activity 70%, D1 45%, D7 25%, D30 15%, DAU/MAU 30%, 2–4 sessions/day, Pro conversion 1–3%, rating 4.5+. Establish definitions, denominator and sample windows before evaluating. Aggregate retention/revenue research requires privacy-preserving, optional telemetry or separate aggregate Store reporting; local records cannot measure global retention. No personal content in analytics; do not introduce required telemetry. Track ad complaints, opt-outs, conversion and refunds only under reviewed policy.
