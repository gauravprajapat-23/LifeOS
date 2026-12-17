# LifeOS design system

P00-07 • Design specification v0.1 • Source: [LifeOS PRD](LifeOS_PRD.md), P02/P03/P18 and QA-22/23 in [development tracker](DEVELOPMENT_TRACKER.md).

Status: proposed implementation contract. The tokens and patterns below are not implemented UI, usability evidence or a final screen count.

## Visual identity

LifeOS is a calm, compact but approachable daily organizer. Use a restrained violet primary accent, teal supporting accent and neutral surfaces. Give real records and actions priority over ornamental cards, gradients, illustrations and promotional banners. Avoid treating wellness scores as grades, moral judgments or targets users must maximize.

Use Material 3 with Flutter's built-in typography and conventional navigation. Color, type and spacing are centrally sourced; a feature must not invent a second theme. Use semantic roles from ThemeData/ColorScheme and an extension for chart/state-specific colors. Persist System, Light, Dark and AMOLED choices; the system choice follows the OS. AMOLED is a separate dark palette, not a CSS/filter effect. Keep status and navigation bar icons legible.

### Color tokens

| Role | Light | Dark | AMOLED |
|---|---|---|---|
| Background | #FAF9FC | #15131A | #000000 |
| Surface | #FFFFFF | #201E27 | #101014 |
| Surface container | #F1ECF8 | #302C37 | #1A1720 |
| On background / on surface | #202124 | #F5F3F9 | #F5F3F9 |
| Secondary text | #494852 | #C6C2D0 | #C6C2D0 |
| Primary | #4D357E | #D6BBFF | #D6BBFF |
| On primary | #FFFFFF | #281842 | #281842 |
| Secondary | #156A60 | #82D7C7 | #82D7C7 |
| On secondary | #FFFFFF | #00382F | #00382F |
| Error | #A92535 | #FFB3BC | #FFB3BC |
| On error | #FFFFFF | #510015 | #510015 |
| Outline (interactive boundary) | #726C7C | #8B849A | #8B849A |

Proposed token values are adjustable after review. Initial static foreground/background contrast calculations (WCAG relative-luminance formula) are 15.35:1 for light body/background, 16.73:1 dark and 19.07:1 AMOLED. Primary button pairs range from 9.55:1 to 9.88:1, secondary from 6.44:1 to 7.78:1 and error from 6.99:1 to 9.13:1. These calculations do **not** establish accessibility of the rendered app. Test all combinations, component states, overlays, chart labels, disabled labels and elevation surfaces during P02/P18. Aim at minimum 4.5:1 normal text, 3:1 large text and meaningful graphical/UI boundaries; never use color alone.

### Typography and geometry

Use platform fallback fonts supporting English and Devanagari; no network font download. Bundled custom fonts, if chosen, need license and Hindi glyph review. Use text scaling, no fixed text-height containers and no manual truncation of actionable labels. Long numbers/dates should remain legible or wrap.

| Token | Size (logical px) | Purpose |
|---|---:|---|
| Display / prominent number | 32 | Dashboard total, overview |
| Headline | 24 | Screen title |
| Title large | 20 | Section lead |
| Title medium | 16 | Card title |
| Body | 14–16 | Content and input |
| Label | 12–14 | Tab and field labels, units |

Use standard Material text weights and line heights (approximately 1.3–1.5 depending on script). Space on a 4-unit grid: 4, 8, 12, 16, 20, 24, 32. Phone screen horizontal padding 16; card padding 16; tablet outer padding 24–32. Rounded containers generally 16, inputs 12, pills only for status/filter chips. Minimum interactive target 48×48 logical px; visually compact rows may retain larger hit regions.

### Motion and iconography

Use Material or licensed vector icons with consistent visual weight. Pair unfamiliar icons with text and label all actionable icons for assistive tech. Reserve short transitions for causal feedback; honor reduced-motion settings and avoid decorative animation on critical workflows. Never delay local data access for animations. Graphs may animate only once on meaningful updates and expose a nonvisual data summary.

## Navigation and responsive layouts

| Destination | Responsibility |
|---|---|
| Today | Personalized, reactive summaries; show/hide/reorder cards |
| Planner | Calendar, tasks, recurrence and reminders |
| Add | Quick-add action sheet, not a fake screen or unconditional modal |
| Insights | Date-filtered local evidence; empty/not-enough-data states |
| Life | Module directory, profile/preferences and shortcuts to settings |

Keep top-level navigation state and per-destination scroll position when switching tabs; detail/editor routes return to correct originating list. Android Back dismisses transient UI first, then pops the detail route; confirm leaving unsaved changes only where data would be lost. Deep links and widget actions go through the same authorization and repository checks as in-app actions. Search excludes locked data and respects enabled modules. Hide unavailable features while prerequisites are incomplete; do not expose dead buttons. Onboarding can skip optional permission prompts and paid offers; basic app use requires no account or network.

Phone: single-column list/detail layout and bottom destinations. At a proposed width breakpoint of 600 logical pixels, adapt to navigation rail and optional list/detail panes; at 840+ use constrained card grids where content allows. Keep Add as a labeled action. Do not assume all tablets have a wide or landscape viewport. Ensure keyboard and safe-area insets, bottom sheet scrolling, focus visibility, accessible reorder alternatives and layout at 320px width and increased text scale. Do not nest independent scrolling regions without a deliberate reason.

## Reusable component contracts (P02)

| Component | Behavior and accessibility requirements |
|---|---|
| App scaffold/screen title | Safe areas, adaptive navigation, predictable back and scroll behavior; one meaningful title |
| Action button | Clear verb, explicit disabled reason if relevant; action completion feedback and no duplicate write while pending |
| Form field | Permanent label, helper/error separate, correct keyboard and focus order; inline validation and preserved input on error |
| List row/card | Semantic heading and data, accessible action labels; large hit target, no hidden gestures required |
| Empty state | State why no records exist; actual primary create/import action where implemented, not false zeros |
| Processing | Inline activity/progress with understandable status; retain previous data when safe; prevent accidental double writes |
| Failure/recovery | Brief non-sensitive error, retry or safe recovery path; retain user data, never show raw exception or secrets |
| Permission-denied | Explain purpose, optional fallback, settings shortcut only if applicable; do not repeatedly request |
| Offline state | Use local content normally; label only actions that actually require connection and allow returning to core feature |
| Confirmation dialog | Specific scope/consequence; destructive action clearly separate and deliberate; do not expose secrets in text |
| Snackbar/undo | Confirm committed result (not just button press), undo only when supported with actual inverse operation |
| Date/time picker | Localized display, explicit date and time, clear selected state, accessible correction for DST ambiguity |
| Chart/summary | Real values, dated range and units, accessible text/table alternative, meaningful axis/legend, insufficient-data state |
| Protected screen | Redacted preview/recents and no sensitive metadata while locked; no advertising, clear lock/retry flow |

## Daily user journeys and module layouts

Every released module must support the complete user story in the PRD rather than only an overview. Use list/overview, editor/detail, histories and settings as applicable. This is a coverage map; route counts are not verification.

| Module | Core layout/action pattern |
|---|---|
| F01 Today | Date, quick actions, user-configurable card order/visibility; planner/habit progress, wellness values, permitted finance summary, events and evidence-based insights; unavailable data explicitly labeled |
| F02 Planner | Calendar day/week/month, task list with status/priority, create/edit/duplicate, recurrence and reminder options, subtasks, history, reports, filters and accessible scheduling alternative |
| F03 Habits | Today's check-ins and numeric controls; edit schedules/rest periods; history heatmap with text summary, streak explanation, templates, archive and badge history |
| F04 Diary/mood | Protected calendar/list and editor; explicit mood/tag/attachment entry; save state, lock, reminders, export preview and privacy-preserving historical summaries |
| F05 Finance | Account/category/budget overview by currency; transaction entry with distinct income, expense and transfer flows; recurrence, bills, savings, receipts, date ranges, reports and export |
| F06 Goals | Target/milestone details; logs and linked source actions, savings goal, vision board, deadline/reminder, reflection and archive; real progress counts only |
| F07 Dates | Upcoming events/countdowns, recurrence and leap-day choice, advance reminders, optional contact import, gift/notes and explicit share |
| F08 Vault | Locked landing state, authenticated file grid/list, import/camera, encrypted preview/search, expiry, scanning/crop, explicit temporary sharing, deletion and auto-lock; never preview unlocked content on recents |
| F09 Water | User-set goal, quick amount entries and edit/undo, unit preference, history and reminder/quiet hours; no medical default claims |
| F10 Sleep | Bed/wake time with local date/zone, logs and naps, optional quality/notes and own goals; optional device integration; descriptive trend labels |
| F11 Score | Explain components, applicable weights, coverage, history; show unavailable when no recorded components; make clear that score is not personal worth |
| F12 Widgets | Actual widget styles, privacy controls and configuration; default to redacted sensitive data; feedback for quick actions and updates |
| F13 Recap | Month/quarter/year range, real totals and sufficient-data states, optional reduced-motion stories, share preview/field confirmation, export/history |
| F14 Insights | Rule-based cards with date range, sample/denominator, comparison explanation, dismiss/settings; no causation or health diagnosis claims |
| F15–F25 | Skippable onboarding; local search; reminders and permission settings; backup/export/restore flow; security settings; theme/language/preferences; monetization/restore, achievements, accessible local diagnostics/help/legal |

Dashboard data must come from repository-backed state; do not duplicate stored values across cards, invent sample statistics in production or advertise unsupported modules. Show empty state rather than assigning a life score to someone with no applicable data. Distinguish incomplete activity from missing data.

## Monetization and privacy design

Core flows, security, backup, restore, export and access to existing records remain usable by free users. Premium paywalls disclose features, localized store price, billing interval, renewals and restoration; no preselected trick flows. Pending/canceled/unavailable states are honest. Ads occupy bounded appropriate nonsensitive positions only after necessary consent; no app-open ads initially, no ads in vault, diary, editing, restore, purchase or other sensitive workflows. Ad failure collapses its container and leaves all core actions usable. Settings includes clear privacy disclosures and accessible data management. Avoid displaying financial/diary content on cards/widgets without explicit display choices.

## Design acceptance (P02/P18)

- Implement tokens and reusable components; review feature screens against component contracts.
- Test light, dark and AMOLED rendering; use rendered contrast measurements including focus/selected/error states.
- Verify TalkBack reading order, names, actions and chart summaries; keyboard/focus behavior; text scale at 1.0, 1.3 and 2.0 or supported system range.
- Test English and Hindi with actual translated strings, long labels, numbers, units, narrow width and tablet/landscape; do not rely on fixed widths.
- Capture compact phone and tablet screenshots of loading, empty, populated, error, denied, offline, recovery and dark states as applicable using synthetic records.
- Test navigation, keyboard/insets, unsaved changes, double taps, lock/auto-lock and accessibility alternatives to drag actions.
- Record findings and actual device/runner evidence in the tracker. P00 design documentation is reviewable; P02/P18 remain pending until implemented and tested.
