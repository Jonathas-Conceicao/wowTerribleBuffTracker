---
phase: 95-overlay-appearance-duration-indicator-and-preview
plan: 04
subsystem: proc-overlays
tags: [merge-mode, overlays, cdm]
requirements: [PROC-11]
key-files:
  modified: [ProcOverlays.lua, MergeMode.lua, CDMTab.lua]
metrics:
  completed: 2026-11-30
---

# Phase 95 Plan 04: Hide the buff's CDM item (PROC-11) Summary

PROC-11: KEPT. An overlay with `hideBuff` set, in the active section, with Merge Mode on and no preview state, leaves its cooldownID unpublished so Blizzard's frame returns to its parked viewer.

## Mechanism
- `ns:IsCooldownIDHiddenByOverlay(cooldownID)` in ProcOverlays.lua: reads `cooldownIDToKey`, true only for `hideBuff == true` and the active section; no allocation, secret ids answer false.
- `hideBuff` row in APPEARANCE_FIELDS (false normalises to absent). `QueueMergeShownSlots` is called from SetOverlayAppearance, SetOverlaySection, RemoveOverlay and from Resolve when the tracked set changed.
- MergeMode.lua `RefreshMergeShownSlots`: the entry is not published when hidden (`cdmShown = false`), and never while `previewing`.
- CDMTab.lua: `overlayHideBuff` checkbox (edit dialog, overlays only), tooltip says "Merge Mode only"; saved only when touched.
- No new call on a CDM frame: the diff against 82adb00 adds no SetParent/SetAlpha/SetShown/Hide to MergeMode.lua or MergeReanchor.lua.

## Trace (step 5)
- Display.lua icons 1761-1779 and bars 1505-1508 call `ns:AttachMergedItem` only for entries in the published list; a hidden entry is absent, so no cell exists.
- MergeReanchor.lua PlaceItem 374-377: no cell -> `ReleaseItem` (335-355), the existing STEAL-15 path.
- The frame stays in `viewer.itemFramePool`, so the overlay's reads keep working.

## Deviations
- [Rule 1] The plan said Tracked Buffs stays published whole when hidden, relying on `cdmShown = false` to stop attaching. That holds only for Centered runs: in a plain grid Display.lua (1774-1779) attaches whenever `cdmFrameVisible ~= false`, so Blizzard's frame would still be placed. The hidden entry is therefore left out of the published list for every container, including Tracked Buffs. Effect: the remaining buffs close up in a grid container, and the container size follows the published count.
- Checkbox uses plain GameTooltip SetText/AddLine (the file's existing pattern).

## Verification
- Task 1 and 2 gates pass; stylua clean; CDMTab/MergeMode/ProcOverlays are crlf with no CRCRLF; aura-read-gate, overlay-art-check, migrate-dryrun selftest pass; deployed with install.bat.
- In-game checks (icon/bar gone, gap closes, overlay still drains, preview shows it, taintLog) are deferred to Phase 102.

## Commits
- 12af20c feat(95-04): hide the buff's CDM item in Merge Mode via overlay hideBuff
- Task 2 commit: the checkbox in CDMTab.lua (see git log)
