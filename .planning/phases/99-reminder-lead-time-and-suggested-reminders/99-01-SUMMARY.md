---
phase: 99-reminder-lead-time-and-suggested-reminders
plan: 01
subsystem: engine
tags: [reminders, lead-time, edit-path]
requires: []
provides:
  - ns:DefaultReminderLead(duration)
  - ns:ReminderInLead(timer, now, entry) reading entry.leadTime
  - ns:IsEditableTracker admitting a non-orphan metaReminder with duration > 0
  - ns:UpdateMetaReminderLead(key, fields, fieldKeys)
  - metaReminder route in ns:UpdateTrackedBuff
affects: [99-03 (dialog field pre-fill and save)]
tech-stack:
  added: []
  patterns: [Phase 76 dedicated single-purpose edit writer, "not read means not written" fieldKeys contract]
key-files:
  created: []
  modified: [BuffEngine.lua]
decisions:
  - "A reminder with no saved leadTime uses max(duration * 0.1, 1) on the timer's live duration; the default is never written by a read, load or migration"
  - "A lead time longer than the duration is refused, not clamped; bound is lead > duration so a 1s default is never refused"
  - "Only a non-orphan class-buff reminder with duration > 0 is editable (permanent auras have no lead window)"
requirements-completed: [LEAD-01, LEAD-02, LEAD-03]
metrics:
  completed: 2026-12-01
  tasks: 2
  files: 1
---

# Phase 99 Plan 01: Reminder lead time, engine half Summary

`ns:ReminderInLead` now uses a reminder's saved positive `leadTime`. Without one it falls back to the shared `ns:DefaultReminderLead` (10% of the duration, at least 1s). Class-buff reminders get a lead-only edit path, `ns:UpdateMetaReminderLead`, which writes `entry.leadTime` and nothing else.

## Gate pre-run (before any edit)

| Gate | Result on 37c1106 | Why |
|------|-------------------|-----|
| Task 1 `<automated>` | FAIL (exit 1) | first clause: no `function ns:DefaultReminderLead(duration)`; both callers still used the two-argument `ReminderInLead` |
| Task 2 `<automated>` | FAIL (exit 1) | first clause: no `ns.KIND.META_REMINDER` arm in `ns:IsEditableTracker`; no `ns:UpdateMetaReminderLead` |
| Guard: `ApplyMetaReminderDef` / `AddSuggestedTracker` / `ENGINE_OWNED` mention `leadTime` | PASS (0 / 0 / 0) | already true, still true after |
| Guard: `aura-read-gate.js --selftest`, `reminders-doc-check.js --selftest` | PASS | still pass after |

Both gates failed for the right reason, because the new code was missing. After the edits, both pass. The gates were extracted verbatim from the plan and contained no HTML entities.

## Tasks

| Task | Name | Commit |
|------|------|--------|
| 1 | Per-entry lead time in the lead predicate (LEAD-01, LEAD-02) | b73c1a7 |
| 2 | Lead-only edit path for class-buff reminders (LEAD-01, LEAD-03) | 10b4086 |

## What changed (BuffEngine.lua)

- `ns:DefaultReminderLead(duration)` sits below `REMINDER_LEAD_FRACTION` / `REMINDER_LEAD_MIN`. It lives on `ns` so the dialog in plan 99-03 can pre-fill the field with it.
- `ns:ReminderInLead(timer, now, entry)` reads `entry.leadTime` on every call and checks its type before comparing. A missing, non-number or non-positive value falls back to the default. It never writes the entry and never caches the value on the timer.
- Callers: `ns:GetActiveTimers` passes `ns.db.trackedBuffs[key]`, inside the existing short circuit, so the hot path gains one hash lookup only for reminder keys outside config or Edit Mode, with no allocation. `ns:ReminderGate` passes `entry`. `ns.db` is always set there because `ns.reminderAuraID` is built from `ns.db.trackedBuffs`.
- `ns:IsEditableTracker` gained the arm META_REMINDER, not an orphan, `type(duration) == "number"`, duration > 0. Its comment block was rewritten and keeps the Review 80 IN-04 cap warning.
- `ns:UpdateMetaReminderLead` follows the shape of `ns:UpdateTrackedItemBuff`. It re-checks that the entry exists, its kind, and that it is not an orphan. It writes only when `fieldKeys` lists `leadTime`, and refuses without writing on "Enter a lead time" or "Lead time cannot be longer than Duration". It ends with `ns:FinishTrackerEdit`.
- `ns:UpdateTrackedBuff` routes a metaReminder there, after the bag-item route and before `"Invalid spell ID"`.
- No migration. `ENGINE_OWNED`, Add/Remove and Providers.lua are untouched. LEAD-03 holds through the existing removal and the fresh entry created on re-drag; the guard gates confirm it.

## Checks

- `stylua .` was clean, and `git ls-files --eol BuffEngine.lua` shows `i/lf w/crlf`.
- `node scripts/migrate-dryrun.js --selftest` passed 16 cases. `node scripts/reminders-doc-check.js` passed. `node scripts/aura-read-gate.js` passed.
- Deployed with `scripts/install.bat` to retail, ptr, beta, forever and classic_era with no errors in the output.

## Deviations from Plan

None in the code: the plan was executed as written.

Interim state, recorded as the conservative reading. Until plan 99-03 lands, right-click Edit on a class-buff reminder opens today's full dialog. The title falls back to "Edit Buff Tracker", and Save routes to `ns:UpdateMetaReminderLead` without `leadTime` in `fieldKeys`. That save writes nothing and only prints "Updated ... (reminder)". It causes no error and no data change. I added no UI-side guard, because 99-03 owns the dialog.

## Deferred in-game checks (Phase 102 Testing Pass)

- A never-edited user reminder and a never-edited class-buff reminder appear at 10% of the buff's duration (min 1s), as before.
- A reminder with a saved lead time appears that long before the buff ends.
- A class-buff reminder with a duration shows Edit. A permanent one (for example Devotion Aura) and an orphan do not.

## Known Stubs

None.

## Self-Check: PASSED

- BuffEngine.lua contains `function ns:DefaultReminderLead(duration)` and `function ns:UpdateMetaReminderLead(key, fields, fieldKeys)`.
- Commits b73c1a7 and 10b4086 are present on milestone/v0.6.0-proc-overlay-meta-trackers.
