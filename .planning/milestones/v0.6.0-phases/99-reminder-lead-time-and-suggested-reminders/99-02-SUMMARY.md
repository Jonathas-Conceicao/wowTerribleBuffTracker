---
phase: 99-reminder-lead-time-and-suggested-reminders
plan: 02
subsystem: ui
tags: [reminders, suggested, cdm-tab]
requires: []
provides:
  - tracked-key guard in the Reminders-tab Suggested loop
affects: [99-03 (edits CDMTab.lua after this)]
tech-stack:
  added: []
  patterns: [render-time trackedBuffs guard copied from the item catalogue loop (ITEM-02)]
key-files:
  created: []
  modified: [CDMTab.lua]
decisions:
  - "Tracked means the key exists in ns.db.trackedBuffs in any section, Not Displayed included"
  - "Delete-zone isFromSuggested cancel and AddSuggestedTracker's move branch kept for Cooldowns-tab meta tiles"
requirements-completed: [SUG-03]
metrics:
  completed: 2026-12-01
  tasks: 1
  files: 1
---

# Phase 99 Plan 02: Suggested hides tracked class-buff reminders Summary

The Reminders tab's Suggested section now skips any class-buff reminder whose key is already in `ns.db.trackedBuffs`, in any section. Deleting the reminder brings its tile back on the next redraw. This reverses the Phase 57.4 MREM-02 choice to keep the tile.

## Gate pre-run (before any edit)

| Gate | Result on 10b4086 (after 99-01; CDMTab.lua unchanged since 37c1106) | Why |
|------|------|-----|
| Task 1 `<automated>` | FAIL (exit 1) | first clause: the Suggested loop had no `if not ns.db.trackedBuffs[reminderKey] then`; the MREM-02 comment "A tile stays after its reminder exists" and "class-buff tile stays offered once tracked" were both present |

The gate failed for the right reason. After the edit it passes.

## Tasks

| Task | Name | Commit |
|------|------|--------|
| 1 | Hide tracked class-buff reminders in Suggested (SUG-03) | 9fca463 |

## What changed (CDMTab.lua)

- The loop body is wrapped in `if not ns.db.trackedBuffs[reminderKey] then ... end`. `suggestedSlot` advances only for a tile that is actually placed, so the slots stay contiguous after the reserved + and settings squares. The guard runs at render time only, with no new table and no new call.
- The comment above the loop now describes SUG-03.
- The delete-zone comment now names the Cooldowns-tab meta tiles (Lust, Trinket, Pot) as the case that still needs the `isFromSuggested` cancel. The `if not tbtDragState.isFromSuggested then` code is unchanged.
- `AddSuggestedTracker`'s already-tracked move branch is unchanged. No refresh call was added, because both delete paths already call `ns:RefreshTBTSections()`.

## Checks

- `stylua .` was clean, and `git ls-files --eol CDMTab.lua` shows `i/lf w/crlf`.
- migrate-dryrun selftest, reminders-doc-check and aura-read-gate all pass, as part of the gate run.
- Deployed with `scripts/install.bat` to all five client folders with no errors.

## Deviations from Plan

None. The plan was executed as written.

## Deferred in-game checks (Phase 102 Testing Pass), on Forever and retail

- Drag a class-buff reminder from Suggested into a container: its tile leaves Suggested.
- Hide it (Not Displayed): the tile still does not come back.
- Remove it, once with right-click Remove and once by dropping it on the delete zone: the tile returns to Suggested.
- Drag a Suggested tile onto the delete zone: nothing is removed.

## Known Stubs

None.

## Self-Check: PASSED

- CDMTab.lua contains `if not ns.db.trackedBuffs[reminderKey] then`.
- Commit 9fca463 is present on milestone/v0.6.0-proc-overlay-meta-trackers.
