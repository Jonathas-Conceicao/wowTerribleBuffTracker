---
phase: 96-forever-suggested-procs
plan: 04
subsystem: cdm-tab
tags: [overlay, suggested, forever, procs, dialog]
requires: [96-02, 96-03]
provides: [Suggested proc tiles, CommitSuggestedOverlayDrop, "Add to Overlays" menu, overlay-kind-aware dialog]
key-files:
  created: []
  modified: [CDMTab.lua, CLAUDE.md]
metrics:
  completed: 2026-11-30
---

# Phase 96 Plan 04: Overlays tab wiring for Forever procs Summary

Suggested under Overlays lists `ns:ProcSuggestionKeys()` tiles after the + and settings squares
(proc spell icon). Drag onto Overlays / Not Displayed places a metaOverlay at the drop index
(`CommitSuggestedOverlayDrop`, declared above EndDrag); delete zone, Suggested or nowhere cancels.
Right-click offers "Add to Overlays" only, with the key captured at menu open. A Suggested proc
tile's tooltip drops the CDM-tracking warning; a placed tile keeps it. The edit dialog uses
`ns:IsOverlayKind(ctx.kind)` at the 9 shared sites, `ctx.kind = ns:KeyKind(key)` on edit, and an
"Edit Overlay" title for META_OVERLAY; Art / Position / Size / Colour prefill through the key so
untouched fields show the proc's defaults, and Save still writes only touched fields.
`OverlayArtDefaultColor` is gone (replaced by `ns:OverlayDefaultColor`). CLAUDE.md's four
Architecture bullets describe the additions.

## Commits
- 00f5bce: Suggested proc tiles, drag/right-click placement, tooltip (Task 1)
- b52507e: dialog for both overlay kinds, key-aware defaults, CLAUDE.md bullets (Task 2)

## Verification run
- 5 non-comment `ns.KIND.USER_OVERLAY` references remain (the add-only sites); 9 `ns:IsOverlayKind(ctx.kind)`.
- aura-read-gate, overlay-art-check (+ selftest 23), migrate-dryrun selftest (16), reminders-doc-check: PASS.
- `node scripts/png2blp.js`: no WARNING; `git status --short Media/` empty.
- install.bat deployed 37 files incl. all 12 `Media\Textures\overlay_*.blp`, no "not tracked by git"
  warning, to `_retail_`, `_ptr_`, `_beta_`, `_forever_` and `_classic_era_`.

## Deviations from Plan
- The ctx comment above the dialog also corrects its stale "USER_OVERLAY (add only)" wording, since
  Phase 95 added overlay edit mode.
- In-game checks (listed in the plan's verification) are deferred to Phase 102, recorded as
  human_needed in 96-VERIFICATION.md.

## Self-Check: PASSED
