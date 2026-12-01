---
phase: 96-forever-suggested-procs
plan: 03
subsystem: proc-overlays
tags: [overlay, forever, procs, defaults]
requires: [96-01, 96-02]
provides: [ProcRowForKey, ns:OverlayDefaultColor, "ns:OverlayPosition/Scale/Art/Color(entry, key)", ns:ProcSuggestionKeys, ns:AddSuggestedOverlay]
key-files:
  created: []
  modified: [ProcOverlays.lua]
metrics:
  completed: 2026-11-30
---

# Phase 96 Plan 03: ProcRow defaults and the Suggested data API Summary

The four appearance accessors take an optional key and resolve record field -> ProcRow value (only
for a metaOverlay key with a registered row) -> global default; `ns:OverlayDefaultColor(key, artID)`
gives the unset colour (row colour, else the art's defaultColor, else white). ns:ShowOverlayArt passes
the key to all four. `ns:ProcSuggestionKeys()` lists the player's class procs on Forever (resolving
spells only, placed ones excluded, empty on retail); `ns:AddSuggestedOverlay(key, section)` writes a
bare record for a registered row only, or moves an already-placed key.

## Commits
- 1412b90: key-aware accessors, ProcRowForKey, ns:OverlayDefaultColor, ShowOverlayArt (Task 1)
- 73dccd0: ns:ProcSuggestionKeys, ns:AddSuggestedOverlay, row.key (Task 2)

## Deviations from Plan
- **row.key minted once at load in ProcRow** instead of `ns:TrackerKey` per ProcSuggestionKeys
  call, so the Suggested listing allocates nothing (Core.lua loads before ProcOverlays.lua, so
  ns:TrackerKey exists at load). Behaviour unchanged.
- ns:AddSuggestedOverlay returns a single `ok` boolean (no reason string): its only callers are the
  menu and drop handlers, which never show a reason.
- Clearcasting's key is `metaOverlay:11213` (orchestrator correction, see 96-01-SUMMARY), so the
  plan's "known risk" (12536 matching through linkedSpellIDs) no longer applies; ns:SpellPreview is
  asked for 11213, the talent the probe saw the CDM item track.

## Self-Check: PASSED
- All Task 1 and Task 2 gates pass (placement-order checks included); aura-read-gate, overlay-art-check
  and reminders-doc-check PASS; ProcOverlays.lua w/crlf, no CRCRLF; stylua parses it.
