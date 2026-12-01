---
phase: 99-reminder-lead-time-and-suggested-reminders
plan: 03
subsystem: ui
tags: [reminders, lead-time, cdm-tab, dialog]
requires: [99-01, 99-02]
provides:
  - leadTime TRACKER_FIELDS def (reminders only, General, under Duration)
  - BuildDurationRow labelText argument
  - DurationFieldEnabled enabled() hook
  - metaReminder relevance rule in RefreshState and three flagged defs
  - "Edit Reminder" title for META_REMINDER; Advanced side tab hidden for it
affects: [102 (Testing Pass in-game checks)]
tech-stack:
  added: []
  patterns: [ADD-05 suggestion state reused for the lead default, per-kind relevance flag on field defs]
key-files:
  created: []
  modified: [CDMTab.lua]
decisions:
  - "The Lead time box follows Duration only while empty or holding its own last suggestion; a saved lead time is never replaced"
  - "Bound is lead > duration (equal allowed), matching the 99-01 engine bound"
  - "A class-buff reminder edit makes only spellPreview, duration (greyed) and leadTime relevant"
requirements-completed: [LEAD-01, LEAD-02, LEAD-03]
metrics:
  completed: 2026-12-01
  tasks: 2
  files: 1
---

# Phase 99 Plan 03: Reminder lead time, dialog half Summary

The tracker dialog now has a Lead time box, right under Duration, for user and class-buff reminders only. It is typed and formatted like Duration and pre-filled with `ns:DefaultReminderLead(duration)`. It follows Duration until the user types in it, and on confirm the value shown is saved like a typed one. Right-click Edit on a placed class-buff reminder with a duration opens "Edit Reminder" with only the spell preview, a greyed Duration and the Lead time box, and no Advanced tab. Save goes through the existing `ns:UpdateTrackedBuff` edit call, which routes to `ns:UpdateMetaReminderLead` (99-01).

## Gate pre-run (before any edit, on d45b7c6)

| Gate | Result | Why |
|------|--------|-----|
| Task 1 `<automated>` | FAIL (exit 1) | first clause: `BuildDurationRow` had no `labelText` parameter; no `id = "leadTime",` def |
| Task 2 `<automated>` | FAIL (exit 1) | first clause: no `def.metaReminder == true` in RefreshState; no `DurationFieldEnabled`, no META_REMINDER title |
| Guard: `AddSuggestedTracker` has no `leadTime` | PASS | still passes after |
| Guard: confirm edit call unchanged | PASS | still passes after |
| Guard: `aura-read-gate.js --selftest`, `reminders-doc-check.js --selftest` | PASS | still pass after |

The gates were extracted verbatim from the plan into script files (no HTML entities present). Both failed because the new code was missing, and both pass after the edits.

## Tasks

| Task | Name | Commit |
|------|------|--------|
| 1 | Lead time box under Duration, typed like durations and pre-filled with the default (LEAD-01, LEAD-02) | 097701f |
| 2 | Lead-only edit mode for class-buff reminders (LEAD-01, LEAD-03) | 65a9a92 |

## What changed (CDMTab.lua)

- `BuildDurationRow(row, y, onChange, x, labelText)` takes an optional label. The two Duration callers are unchanged.
- The new `leadTime` def sits between `duration` and `overlayNote`. Its `visible` checks `ns.REMINDER_KINDS[ctx.kind]`. `build` captures `dialog.GetFieldState("duration")`. `prefill` fills only a saved positive number and clears the suggestion state. `update` follows the ADD-05 shape and keys on Duration's read value. `read` is `ReadDurationBox`. `validate` rejects an empty value ("Enter a lead time"), an unparseable one (`DURATION_HINT`), and one longer than Duration ("Lead time cannot be longer than Duration"). It returns false with no message when Duration has no value, because Duration's own validate owns that message.
- `overlayNote`'s comment now names leadTime as well.
- RefreshState relevance is now ANDed with `ctx.kind ~= ns.KIND.META_REMINDER or def.metaReminder == true`. Three defs carry `metaReminder = true`: `spellPreview`, `duration` and `leadTime`.
- `DurationFieldEnabled`, declared below `NotItemField` and above TRACKER_FIELDS, greys Duration for META_ITEM and META_REMINDER. `NotItemField` and its other users are unchanged.
- `EDIT_TITLE_BY_KIND[ns.KIND.META_REMINDER] = "Edit Reminder"`. `OpenForEdit` uses `advancedSideTab:SetShown(ctx.kind ~= ns.KIND.META_REMINDER)`.
- The right-click menu comment is updated. The code is unchanged.
- No copy of the 10% / 1s constants exists in CDMTab.lua, and no confirm-handler branch was added.

## Checks

- `stylua .` is clean. `git ls-files --eol CDMTab.lua BuffEngine.lua` shows `i/lf w/crlf` for both.
- `node scripts/migrate-dryrun.js --selftest` passed 16 cases. `node scripts/reminders-doc-check.js` passed (144 Forever, 15 retail IDs). `node scripts/aura-read-gate.js` passed.
- Deployed with `scripts/install.bat` to retail, ptr, beta, forever and classic_era. The full output was read and shows no errors.

## Deviations from Plan

None in the code. The plan was executed as written.

Noted for the record, not a change: a user reminder saved before Phase 99 has no `leadTime`. When it is edited, the box shows the default, and Save writes that value (the locked pre-fill decision). After that, the saved lead no longer follows a later Duration change. This is the intended behaviour, not a bug.

## Deferred in-game checks (Phase 102 Testing Pass), on Forever and retail

- Add a user reminder with Duration 30m: Lead time shows 3m. Change Duration to 10m: Lead time follows to 1m. Type 45s into Lead time, then change Duration: Lead time stays 45s. Save and reload: Edit shows 45s.
- Lead time 40m with Duration 30m: Save is disabled and shows "Lead time cannot be longer than Duration". Lead time "2min": Save is disabled and shows the units hint.
- The buff and cooldown add dialogs show no Lead time box. The overlay dialog is unchanged.
- Forever: right-click a placed class-buff reminder (for example a blessing) and choose Edit. Expect the "Edit Reminder" title, the portrait and name (research assumption A5), a greyed Duration, no Advanced tab, and Lead time pre-filled with 10% and focused. Set 2m and Save: the reminder appears 2 minutes before the buff ends. Reload: the value is kept.
- Remove that reminder, drag it again from Suggested, and Edit it: Lead time is back to the 10% default (LEAD-03).
- A permanent-aura class-buff reminder (duration 0) has no Edit entry.
- After a class-buff reminder edit, open a user buff or cooldown edit: the Advanced tab is back.

## Known Stubs

None.

## Self-Check: PASSED

- CDMTab.lua contains `id = "leadTime",`, `local function DurationFieldEnabled(_, ctx)` and `[ns.KIND.META_REMINDER] = "Edit Reminder",`.
- Commits 097701f and 65a9a92 are present on milestone/v0.6.0-proc-overlay-meta-trackers.
