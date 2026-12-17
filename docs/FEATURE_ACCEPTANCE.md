# LifeOS feature acceptance matrix

Planning snapshot: 17 December 2026 (IST) | Branch: `development/lifeos-foundation` | [Source commit](https://github.com/gauravprajapat-23/LifeOS/commit/c1c0148880dbfa04cd55a87febd7ea9bd7ebbd2e).

All outcomes below are proposed execution criteria, not test results. Original IDs and status are retained. Acceptance requires validated inputs, real persistence after restart, offline behavior, relevant error states, localization/accessibility, and security before enabling private records. Platform behavior requires device evidence.

## LOS-F01 — Today dashboard

| Task ID | Original capability | Acceptance check | Additional dependency | Status |
| --- | --- | --- | --- | --- |
| LOS-F01-01 | Greeting/date. | Date changes at local midnight; locale formats date correctly | Baseline phase | PENDING |
| LOS-F01-02 | task summary. | Create/complete overdue and due tasks; counts match queries | Baseline phase | PENDING |
| LOS-F01-03 | habit summary. | Log scheduled habits; completed and due counts update | Baseline phase | PENDING |
| LOS-F01-04 | life score. | Show score and coverage, unavailable with no samples; depends P12 | P12 | PENDING |
| LOS-F01-05 | water/sleep summary. | Log water/sleep; display exact daily amounts/duration; depends P11 | P11 | PENDING |
| LOS-F01-06 | expense/budget summary. | Currency-separated period totals and budget status match ledger; depends P08 | P08 | PENDING |
| LOS-F01-07 | upcoming events. | Upcoming events sorted by next occurrence; depends P09 | P09 | PENDING |
| LOS-F01-08 | reorder/hide cards. | Reorder and hide, restart; order and visibility persist | Baseline phase | PENDING |
| LOS-F01-09 | quick add. | Quick add writes exactly once using each enabled source repository | Baseline phase | PENDING |
| LOS-F01-10 | morning/evening check-in. | Morning/evening check-ins persist by local date without duplicates | Baseline phase | PENDING |
| LOS-F01-11 | offline insights. | Show only eligible locally computed insights with reason/range; depends P13 | P13 | PENDING |
| LOS-F01-12 | reactive refresh. | Subscribe to committed records; edit/delete updates without reopening | Baseline phase | PENDING |

## LOS-F02 — Planner

| Task ID | Original capability | Acceptance check | Additional dependency | Status |
| --- | --- | --- | --- | --- |
| LOS-F02-01 | Task CRUD and duplicate. | Create/edit/delete/duplicate task; duplicate has distinct ID; restart persists | Baseline phase | PENDING |
| LOS-F02-02 | day/week/month calendar. | Navigate day/week/month across year boundary with matching occurrences | Baseline phase | PENDING |
| LOS-F02-03 | priorities. | Change priority and sort; verify saved value | Baseline phase | PENDING |
| LOS-F02-04 | subtasks. | Add/check/delete subtasks; counts and parent state consistent | Baseline phase | PENDING |
| LOS-F02-05 | recurrence. | Generate occurrences twice; exactly one per schedule key; edit preserves history | Baseline phase | PENDING |
| LOS-F02-06 | categories/tags/colors. | Create assign rename delete category/tag; filter matches and contrast passes | Baseline phase | PENDING |
| LOS-F02-07 | due dates. | Date/time editable; all-day and timezone semantics preserved | Baseline phase | PENDING |
| LOS-F02-08 | local notifications. | Grant/deny permission; schedule/cancel real reminder with stable ID | P04-01/02/03 | PENDING |
| LOS-F02-09 | overdue management. | Overdue uses injected clock; completed task excluded | Baseline phase | PENDING |
| LOS-F02-10 | snooze/reschedule. | Snooze/reschedule replaces old OS schedule without duplicate | Baseline phase | PENDING |
| LOS-F02-11 | notes/attachments. | Save note and private imported attachment; lifecycle and deletion verified | Baseline phase | PENDING |
| LOS-F02-12 | search/filter/sort. | Search/filter/sort combination yields expected paginated results | Baseline phase | PENDING |
| LOS-F02-13 | completion history. | Complete/reopen recurring occurrence; history remains intact | Baseline phase | PENDING |
| LOS-F02-14 | reports. | Report totals match fixture time window | Baseline phase | PENDING |
| LOS-F02-15 | drag scheduling. | Drag with alternative accessible move; persisted date and reminder update | Baseline phase | PENDING |
| LOS-F02-16 | optional device calendar. | Opt-in calendar; deny/revoke leaves local planner usable; dedup import | Baseline phase | PENDING |

## LOS-F03 — Habits

| Task ID | Original capability | Acceptance check | Additional dependency | Status |
| --- | --- | --- | --- | --- |
| LOS-F03-01 | Custom habits. | Create custom habit; edit/archive preserves logs | Baseline phase | PENDING |
| LOS-F03-02 | templates. | Instantiate template with new ID, editable settings | Baseline phase | PENDING |
| LOS-F03-03 | custom frequency. | Weekly/custom frequencies generate intended scheduled days | Baseline phase | PENDING |
| LOS-F03-04 | positive/reduction habits. | Positive completion and reduction limit evaluated as configured | Baseline phase | PENDING |
| LOS-F03-05 | numeric and binary tracking. | Binary toggle and numeric log validate units and bounds | Baseline phase | PENDING |
| LOS-F03-06 | current/longest streak. | Fixture with misses/rests/revision gives expected current and longest streak | Baseline phase | PENDING |
| LOS-F03-07 | heatmap. | Calendar heatmap derives log values with legend and accessible alternative | Baseline phase | PENDING |
| LOS-F03-08 | completion rate. | Completion rate denominator scheduled applicable days only | Baseline phase | PENDING |
| LOS-F03-09 | reminders. | Reminder opt-in, edit and cancel stable schedule | P04 scheduler | PENDING |
| LOS-F03-10 | badges. | Award once from actual qualifying record, no duplicate on restart | Baseline phase | PENDING |
| LOS-F03-11 | pause/archive. | Pause/archive removes future schedule while preserving history | Baseline phase | PENDING |
| LOS-F03-12 | rest days. | Rest day is neutral, not missed or falsely completed | Baseline phase | PENDING |
| LOS-F03-13 | monthly reports. | Monthly report matches fixture including schedule edits | Baseline phase | PENDING |
| LOS-F03-14 | recovery suggestions. | Suggestion explains actual pattern; insufficient data suppressed | Baseline phase | PENDING |

## LOS-F04 — Diary and mood

| Task ID | Original capability | Acceptance check | Additional dependency | Status |
| --- | --- | --- | --- | --- |
| LOS-F04-01 | Local entries. | Create/edit/delete encrypted local entry, reopen after restart | Baseline phase | PENDING |
| LOS-F04-02 | rich text. | Rich text serialized and rendered safely, no executable markup | Baseline phase | PENDING |
| LOS-F04-03 | photos. | Import photo encrypted; remove original grant and temporary plaintext | Baseline phase | PENDING |
| LOS-F04-04 | voice recording. | Record only after microphone permission; cancel/revoke leaves no exposed bytes | Baseline phase | PENDING |
| LOS-F04-05 | mood selection. | Select mood and edit; encrypted persisted value | Baseline phase | PENDING |
| LOS-F04-06 | emotion/activity tags. | Manage emotion/activity tags without leaking into logs | Baseline phase | PENDING |
| LOS-F04-07 | prompts. | Offline prompts load with opt-out | Baseline phase | PENDING |
| LOS-F04-08 | gratitude. | Gratitude entry saved and privately displayed | Baseline phase | PENDING |
| LOS-F04-09 | search/calendar. | Search/calendar only when unlocked; lock clears results | Baseline phase | PENDING |
| LOS-F04-10 | private lock. | Auth/auto-lock and deep-link bypass tests pass | Baseline phase | PENDING |
| LOS-F04-11 | trends. | Descriptive trends computed on actual entries, no diagnosis | Baseline phase | PENDING |
| LOS-F04-12 | on-this-day. | On-this-day uses historical date and private guard | Baseline phase | PENDING |
| LOS-F04-13 | PDF/text export. | Preview export, explicit destination; no residual temporary file | Baseline phase | PENDING |
| LOS-F04-14 | reminders. | Opt-in generic reminders avoid entry content | P04 scheduler | PENDING |

## LOS-F05 — Expense manager

| Task ID | Original capability | Acceptance check | Additional dependency | Status |
| --- | --- | --- | --- | --- |
| LOS-F05-01 | Income/expense. | Income/expense exact minor units; validate invalid and overflow inputs | Baseline phase | PENDING |
| LOS-F05-02 | categories. | Assign category and update historical reporting consistently | Baseline phase | PENDING |
| LOS-F05-03 | cash/bank/wallet accounts. | Create accounts; balance opening amount + ledger by currency | Baseline phase | PENDING |
| LOS-F05-04 | budgets. | Budget period/category limits compare same-currency spending | Baseline phase | PENDING |
| LOS-F05-05 | recurring expenses. | Recurring instance dedup by origin/occurrence key | Baseline phase | PENDING |
| LOS-F05-06 | subscription tracking. | Subscription next date and cost match recurring record | Baseline phase | PENDING |
| LOS-F05-07 | bills. | Bill status and due reminders persist without duplicate | Baseline phase | PENDING |
| LOS-F05-08 | savings. | Savings total derived from actual designated entries | Baseline phase | PENDING |
| LOS-F05-09 | transfers. | Atomic transfer references both accounts; excluded from income/expense | Baseline phase | PENDING |
| LOS-F05-10 | receipts. | Encrypted receipt lifecycle and authorized preview | Baseline phase | PENDING |
| LOS-F05-11 | charts. | Charts reconcile with ledger and accessible totals | Baseline phase | PENDING |
| LOS-F05-12 | CSV/PDF. | CSV/PDF user preview, exact amounts, escape CSV injection | Baseline phase | PENDING |
| LOS-F05-13 | currencies. | Currency precision validated; mixed currencies never silently summed | Baseline phase | PENDING |
| LOS-F05-14 | budget alerts. | Alert once per threshold/period, opt-in | Baseline phase | PENDING |
| LOS-F05-15 | comparisons. | Period comparisons same currency and explicit date windows | Baseline phase | PENDING |

## LOS-F06 — Goals

| Task ID | Original capability | Acceptance check | Additional dependency | Status |
| --- | --- | --- | --- | --- |
| LOS-F06-01 | Short/long-term goals. | Create short/long goals with stable ID | Baseline phase | PENDING |
| LOS-F06-02 | categories. | Category assignment and filters persist | Baseline phase | PENDING |
| LOS-F06-03 | deadlines. | Deadline/date validation and elapsed state | Baseline phase | PENDING |
| LOS-F06-04 | milestones. | Milestone CRUD and progress recompute | Baseline phase | PENDING |
| LOS-F06-05 | numeric progress. | Numeric unit and range validation; history retained | Baseline phase | PENDING |
| LOS-F06-06 | linked tasks/habits. | Link task/habit by stable event ID; retries not double counted | Baseline phase | PENDING |
| LOS-F06-07 | savings goals. | Savings progress matches same-currency verified finance records | P08 | PENDING |
| LOS-F06-08 | vision board. | Vision board assets stored privately, explicit removal | Baseline phase | PENDING |
| LOS-F06-09 | reminders. | Opt-in goal reminders cancel when archived | P04 scheduler | PENDING |
| LOS-F06-10 | celebrations. | Celebration triggered once by actual milestone | Baseline phase | PENDING |
| LOS-F06-11 | reflection. | Reflection persisted privately, no ad/log exposure | Baseline phase | PENDING |
| LOS-F06-12 | archive. | Archive retains historical logs and removes active view | Baseline phase | PENDING |

## LOS-F07 — Important dates

| Task ID | Original capability | Acceptance check | Additional dependency | Status |
| --- | --- | --- | --- | --- |
| LOS-F07-01 | Birthdays. | Create birthday and display correct next date | Baseline phase | PENDING |
| LOS-F07-02 | anniversaries. | Anniversary repeats with year-aware age/count | Baseline phase | PENDING |
| LOS-F07-03 | custom events. | Custom dated event persists and sorts | Baseline phase | PENDING |
| LOS-F07-04 | annual recurrence. | Feb 29 policy Feb 28 or Mar 1 explicit and tested | Baseline phase | PENDING |
| LOS-F07-05 | optional contact import. | Contacts permission opt-in; refusal/revocation leaves manual entry | Baseline phase | PENDING |
| LOS-F07-06 | countdowns. | Countdown handles timezone/date changes | Baseline phase | PENDING |
| LOS-F07-07 | advance reminders. | Advance reminder scheduled once, restored on reboot | P04 scheduler | PENDING |
| LOS-F07-08 | gifts. | Gift list CRUD associated to event | Baseline phase | PENDING |
| LOS-F07-09 | notes. | Private note stored and excluded from reminders | Baseline phase | PENDING |
| LOS-F07-10 | dashboard. | Dashboard read port returns correct next event; depends P06 | P06 core | PENDING |
| LOS-F07-11 | greeting templates. | Offline greeting templates editable before share | Baseline phase | PENDING |
| LOS-F07-12 | share sheet. | Share sheet only after confirming selected fields | Baseline phase | PENDING |

## LOS-F08 — Document vault

| Task ID | Original capability | Acceptance check | Additional dependency | Status |
| --- | --- | --- | --- | --- |
| LOS-F08-01 | PDF/image import. | Select PDF/image through SAF; validate type and bounds; encrypted file | Baseline phase | PENDING |
| LOS-F08-02 | categories. | Assign category privately, locked search excludes metadata | Baseline phase | PENDING |
| LOS-F08-03 | encryption. | AEAD encrypt/decrypt only authenticated bytes; tampered bytes rejected | Baseline phase | PENDING |
| LOS-F08-04 | PIN/biometrics. | Mandatory vault auth with supported PIN/biometric recovery; reject bypass | Baseline phase | PENDING |
| LOS-F08-05 | auto-lock. | Idle/background auto-lock clears decrypted views | Baseline phase | PENDING |
| LOS-F08-06 | expiry alerts. | Generic expiry reminder only on opt-in | P04 scheduler | PENDING |
| LOS-F08-07 | camera capture. | Camera permission just-in-time, temporary files cleaned | Baseline phase | PENDING |
| LOS-F08-08 | secure preview. | Secure preview and recents blank/redacted on actual Android | Baseline phase | PENDING |
| LOS-F08-09 | metadata search. | Search metadata only after valid session; lock clears cached results | Baseline phase | PENDING |
| LOS-F08-10 | encrypted backup. | Cross-device authenticated restore tested; depends P16 | P16 (full recovery; P10 base secure lifecycle earlier) | PENDING |
| LOS-F08-11 | explicit sharing. | Explicit scoped grant with expiry/revoke and cleanup | Baseline phase | PENDING |
| LOS-F08-12 | screenshot protection. | Verify actual screenshot/recents policy on supported Android | Baseline phase | PENDING |
| LOS-F08-13 | offline scan/crop. | Offline scan/crop produces encrypted final asset, no plaintext residue | Baseline phase | PENDING |
| LOS-F08-14 | deletion. | Confirm delete; recover interrupted cleanup without orphan plaintext | Baseline phase | PENDING |

## LOS-F09 — Water

| Task ID | Original capability | Acceptance check | Additional dependency | Status |
| --- | --- | --- | --- | --- |
| LOS-F09-01 | Custom goal. | User-defined positive goal persists; no prescriptive health target | Baseline phase | PENDING |
| LOS-F09-02 | quick amounts. | Quick amounts write once per action; unit validation | Baseline phase | PENDING |
| LOS-F09-03 | bottle sizes. | Bottle presets edited and retained | Baseline phase | PENDING |
| LOS-F09-04 | ml/litre. | ml/litre display conversion round-trip exact | Baseline phase | PENDING |
| LOS-F09-05 | reminders. | Opt-in reminders and quiet hours | P04 scheduler | PENDING |
| LOS-F09-06 | history. | Local-date history matches integer ml records | Baseline phase | PENDING |
| LOS-F09-07 | trends. | Trend periods reflect actual logs | Baseline phase | PENDING |
| LOS-F09-08 | edit/undo. | Edit/undo idempotent; total recalculated | Baseline phase | PENDING |
| LOS-F09-09 | widget. | Native water action same repository and dedup; depends P14 | P14 | PENDING |
| LOS-F09-10 | quiet hours. | Quiet hours crossing midnight suppress reminders | Baseline phase | PENDING |

## LOS-F10 — Sleep

| Task ID | Original capability | Acceptance check | Additional dependency | Status |
| --- | --- | --- | --- | --- |
| LOS-F10-01 | Manual bedtime/wake time. | Manual instants validate end after start; retain timezone metadata | Baseline phase | PENDING |
| LOS-F10-02 | duration. | Cross-midnight/DST duration uses actual elapsed time | Baseline phase | PENDING |
| LOS-F10-03 | subjective quality. | Subjective quality optional; no medical claim | Baseline phase | PENDING |
| LOS-F10-04 | goals. | User-defined sleep goal persists | Baseline phase | PENDING |
| LOS-F10-05 | reminders. | Opt-in reminder handles timezone and cancellation | P04 scheduler | PENDING |
| LOS-F10-06 | history. | History uses recorded local date and timezone | Baseline phase | PENDING |
| LOS-F10-07 | trends. | Trend derived from existing samples; missing data distinct | Baseline phase | PENDING |
| LOS-F10-08 | naps. | Nap recorded separately, no double counts | Baseline phase | PENDING |
| LOS-F10-09 | notes. | Encrypted notes persist and clear when locked | Baseline phase | PENDING |
| LOS-F10-10 | optional Health Connect. | Optional Health Connect permission and import dedup; revoked stays local | Baseline phase | PENDING |
| LOS-F10-11 | consistency. | Consistency measure documented, verified with date fixture | Baseline phase | PENDING |
| LOS-F10-12 | widget. | Widget privacy and refresh tested; depends P14 | P14 | PENDING |

## LOS-F11 — Daily life score

| Task ID | Original capability | Acceptance check | Additional dependency | Status |
| --- | --- | --- | --- | --- |
| LOS-F11-01 | Weighted calculation. | Weighted mean over applicable recorded values; bounded, coverage; no data unavailable | Baseline phase | PENDING |
| LOS-F11-02 | reactive updates. | Update after committed source mutation | Baseline phase | PENDING |
| LOS-F11-03 | history. | Date/versioned snapshots preserve past weights | Baseline phase | PENDING |
| LOS-F11-04 | averages. | Averages exclude unavailable days and show sample count | Baseline phase | PENDING |
| LOS-F11-05 | breakdown. | Breakdown sums to displayed score and explains coverage | Baseline phase | PENDING |
| LOS-F11-06 | preferences. | Change weights with validation/versioning, no history rewrite | Baseline phase | PENDING |
| LOS-F11-07 | disabled-module exclusion. | Disabled module excluded from numerator and denominator | Baseline phase | PENDING |
| LOS-F11-08 | snapshots. | Snapshot unique per date/version, deterministic replay | Baseline phase | PENDING |
| LOS-F11-09 | suggestions. | Suggestions tied to recorded data and never moralize | Baseline phase | PENDING |
| LOS-F11-10 | progress cards. | Progress cards show real source score and missing states | Baseline phase | PENDING |

## LOS-F12 — Widgets

| Task ID | Original capability | Acceptance check | Additional dependency | Status |
| --- | --- | --- | --- | --- |
| LOS-F12-01 | Score. | Score snapshot shows coverage and unavailable state | Baseline phase | PENDING |
| LOS-F12-02 | tasks. | Task list/action uses committed source and stable request ID | Baseline phase | PENDING |
| LOS-F12-03 | habits. | Habit action dedup after process death | Baseline phase | PENDING |
| LOS-F12-04 | water quick add. | Water quick add idempotent and privacy-safe | Baseline phase | PENDING |
| LOS-F12-05 | expenses. | Finance widget hides details by default; explicit enable only | Baseline phase | PENDING |
| LOS-F12-06 | events. | Events widget previews generic upcoming counts by default | Baseline phase | PENDING |
| LOS-F12-07 | goals. | Goal progress from authorized snapshot | Baseline phase | PENDING |
| LOS-F12-08 | shortcuts. | Shortcuts respect lock and route validation | Baseline phase | PENDING |
| LOS-F12-09 | themes. | Theme changes refresh without leaking content | Baseline phase | PENDING |
| LOS-F12-10 | sizes. | Resize supported widgets on launcher; responsive readable layout | Baseline phase | PENDING |
| LOS-F12-11 | refresh. | Refresh after writes/restart; stale indication if unavailable | Baseline phase | PENDING |
| LOS-F12-12 | privacy mode. | Locked device and opt-out show no private data | Baseline phase | PENDING |

## LOS-F13 — LifeOS Wrapped

| Task ID | Original capability | Acceptance check | Additional dependency | Status |
| --- | --- | --- | --- | --- |
| LOS-F13-01 | Yearly/monthly/quarterly recap. | Generate quarter/month/year periods with fixed boundary | Baseline phase | PENDING |
| LOS-F13-02 | task totals. | Task totals reconcile with occurrence logs | Baseline phase | PENDING |
| LOS-F13-03 | streaks. | Streak results match schedule versions | Baseline phase | PENDING |
| LOS-F13-04 | goals. | Goal totals match dedup logs | Baseline phase | PENDING |
| LOS-F13-05 | finance. | Finance period separated by currency and privacy toggle | Baseline phase | PENDING |
| LOS-F13-06 | mood. | Mood data descriptive; insufficient data suppressed | Baseline phase | PENDING |
| LOS-F13-07 | wellness. | Water/sleep correct units and date range | Baseline phase | PENDING |
| LOS-F13-08 | milestones. | Milestones real and unique | Baseline phase | PENDING |
| LOS-F13-09 | animated stories. | Animated story works with reduced-motion setting | Baseline phase | PENDING |
| LOS-F13-10 | share cards. | Share preview selected fields only | Baseline phase | PENDING |
| LOS-F13-11 | PDF. | PDF content equals approved preview, private temp cleanup | Baseline phase | PENDING |
| LOS-F13-12 | privacy filters. | Default excludes sensitive fields; opt-in per export | Baseline phase | PENDING |
| LOS-F13-13 | archive. | Versioned snapshot archive can reopen/delete | Baseline phase | PENDING |

## LOS-F14 — Offline insights

| Task ID | Original capability | Acceptance check | Additional dependency | Status |
| --- | --- | --- | --- | --- |
| LOS-F14-01 | Local rules. | Deterministic local rule versions tested against fixture | Baseline phase | PENDING |
| LOS-F14-02 | period comparisons. | Compare like periods with ranges and sample sizes | Baseline phase | PENDING |
| LOS-F14-03 | habits. | Habit insight derived from actual scheduled completion | Baseline phase | PENDING |
| LOS-F14-04 | spending. | Spending rule respects currency and exact totals | Baseline phase | PENDING |
| LOS-F14-05 | sleep. | Sleep insight descriptive, no medical diagnosis | Baseline phase | PENDING |
| LOS-F14-06 | goals. | Goal insight based on dedup progress | Baseline phase | PENDING |
| LOS-F14-07 | mood. | Mood insight descriptive, never causal or diagnostic | Baseline phase | PENDING |
| LOS-F14-08 | cross-module patterns. | Cross-module pattern uses paired eligible samples; no causal assertion | Baseline phase | PENDING |
| LOS-F14-09 | suggestions. | Suggested action explains rule and can be dismissed | Baseline phase | PENDING |
| LOS-F14-10 | explanations. | Show formula/rule, range, qualifying sample count | Baseline phase | PENDING |
| LOS-F14-11 | minimum samples. | Missing or sub-threshold sample suppresses insight | Baseline phase | PENDING |
| LOS-F14-12 | dismiss/preferences. | Dismiss/preferences persist; disabling source removes eligible results | Baseline phase | PENDING |

## Supporting modules

| ID | Module | Phase | Acceptance | Status |
| --- | --- | --- | --- | --- |
| LOS-F15 | Onboarding | P03 | Skip and resume; first activity persists | PENDING |
| LOS-F16 | Global search | P06 | Search enabled modules; locked data excluded | PENDING |
| LOS-F17 | Notifications | P04 | Opt-in, cancel, reschedule, reboot and quiet hours | PENDING |
| LOS-F18 | Backup/export/restore | P16 | Encrypted portable round-trip; interrupted restore preserves original | PENDING |
| LOS-F19 | Security | P01 | Keystore and authenticated encryption; final audit P19 | PENDING |
| LOS-F20 | Settings | P03 | Preferences persist; module toggles and themes apply | PENDING |
| LOS-F21 | Monetization | P17 | Billing restore and ad failure never block core | PENDING |
| LOS-F22 | Achievements | P05 | Derived from actual logs; no duplicate awards | PENDING |
| LOS-F23 | Localization/accessibility | P18 | English/Hindi, TalkBack, scaling and contrast | PENDING |
| LOS-F24 | Diagnostics/performance | P19 | Redacted logs and benchmark evidence | PENDING |
| LOS-F25 | Help/legal | P21 | Offline help and accurate privacy disclosures | PENDING |
