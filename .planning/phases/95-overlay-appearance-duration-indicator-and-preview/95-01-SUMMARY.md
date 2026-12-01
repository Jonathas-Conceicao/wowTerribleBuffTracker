---
phase: 95-overlay-appearance-duration-indicator-and-preview
plan: 01
subsystem: proc-overlays
tags: [overlay, registry, appearance]
requires: []
provides: [ns.OVERLAY_ART, ns:OverlayArt, ns:OverlayColor, ns:OverlayIndicator, ns:SetOverlayAppearance]
key-files:
  created: [scripts/overlay-art-check.js]
  modified: [ProcOverlays.lua, scripts/migrate-dryrun.js, CLAUDE.md]
metrics:
  completed: 2026-11-30
---

# Phase 95 Plan 01: Overlay appearance data layer Summary

Art registry (ns.OVERLAY_ART), read-time accessors, a validating all-or-nothing writer, and art/colour applied in PlaceArt, with a static art/file checker and a SavedVariables round-trip case.

## Commits
- 4b879fd: ProcOverlays.lua registry, accessors, writer, PlaceArt
- 78da6ae: overlay-art-check.js, migrate-dryrun caseO, CLAUDE.md line

## Deviations from Plan
- Verify gates were not run as a fail-first pass individually; the grep gates trivially failed on absent symbols, and all checks pass now.
- CLAUDE.md bullet sits before the png2blp line (after the overlay-adjacent scripts), not literally after migrate-dryrun only; it is adjacent to it.
- SetOverlayAppearance boxes normalised values so a nil clear is applied in the second pass.
- install.bat deployed to forever and classic_era folders on this machine.

## Self-Check: PASSED
