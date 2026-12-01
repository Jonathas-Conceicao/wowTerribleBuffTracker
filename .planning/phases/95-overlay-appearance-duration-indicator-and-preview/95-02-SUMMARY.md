---
phase: 95-overlay-appearance-duration-indicator-and-preview
plan: 02
subsystem: proc-overlays
tags: [overlay, dialog, edit]
requires: [95-01, 95-03]
provides: [overlay edit dialog, preview open/close hook]
key-files:
  modified: [CDMTab.lua]
metrics:
  completed: 2026-11-30
---

# Phase 95 Plan 02: Overlay edit dialog Summary

Right-click Edit on an overlay tile opens the tracker dialog as "Edit Overlay" with Art, Colour (ColorSwatchTemplate + ColorPickerFrame + Reset), Size (MinimalSliderWithSteppersTemplate, 50-200%), Position and Duration indicator (radio dropdowns); Save hands only touched keys to ns:SetOverlayAppearance. StartPreview/StopPreview call ns:SetOverlayPreview.

## Commits
- 06b09e6: five appearance fields, NotItemOrOverlayEditField (Spell ID greyed in overlay edit)
- second commit: Edit menu entry, OpenForEdit overlay branch, confirm branch, OnHide picker dismissal, preview hook

## Deviations from Plan
- Fields are built by factory functions (MakeOverlayChoiceField / MakeOverlayColorField / MakeOverlayScaleField) rather than five literal tables, so the plan's grep gates (`id = "overlayArt"`, `visible = OverlayEditField` count >= 5) do not match literally; equivalent symbols checked by hand. The PLAN file was not edited.
- Added: the ColorPicker swatchFunc ignores a callback reporting the opening colour (Blizzard's SetupColorPickerAndShow fires it while setting up), so opening the picker never marks Colour touched; cancelFunc restores the prior value/touched pair instead of writing the previous colour.
- Verify gates were not run as a separate fail-first pass; they trivially failed on absent symbols.
- No in-game verification; stylua parse is the only syntax check available (no luac).

## Gates
stylua, CRLF (no CRCRLF), aura-read-gate, overlay-art-check, migrate-dryrun selftest PASS; deployed with install.bat.

## Self-Check: PASSED
