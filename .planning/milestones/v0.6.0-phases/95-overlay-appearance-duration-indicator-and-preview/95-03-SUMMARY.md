---
phase: 95-overlay-appearance-duration-indicator-and-preview
plan: 03
subsystem: proc-overlays
tags: [overlay, drain, preview]
requires: [95-01]
provides: [ns:SetOverlayPreview, ns:ShowOverlayArt(key, silent)]
key-files:
  modified: [ProcOverlays.lua]
metrics:
  completed: 2026-11-30
---

# Phase 95 Plan 03: Duration indicator and preview Summary

A lazily created StatusBar shade per art frame drains over the elapsed part of the aura (SetMinMaxValues(t0, secret expiration) + SetValue(GetTime())), driven by one shared 25 Hz OnUpdate that runs only while a shade is active; ns:SetOverlayPreview shows every active overlay with a looping 6 s fake drain and no sound while the CDM window is open.

## Deviations from Plan
- Both tasks touch only ProcOverlays.lua and were committed together in one commit.
- `presentNow` declaration moved to the top of the file (above the drain engine that reads it); the engine sits before ShowOverlayArt, not in the presence section.
- Verify gates were not run as a separate fail-first pass; they trivially failed on absent symbols.
- Plan 01's stray-edit tooling: no python on this machine, edits done with the Edit tool.

## Accepted limitations
- t0 is taken at the poll tick that sees the aura, up to one poll interval (0.1 s) late.
- A proc already up at /reload or login drains from that moment over its remaining time, not from its real start (spec-locked).

## Phase 102 checks (not verified as working)
- up/left/right fill-style mapping (only down is user-verified).
- Mirrored-half drain (RESEARCH A2/A3); documented fallback is hiding the shade on the flipped half.
- Refresh/re-proc restart (A4).

## Gates
stylua, CRLF (no CRCRLF), aura-read-gate, overlay-art-check, migrate-dryrun selftest all PASS; deployed with install.bat.

## Self-Check: PASSED
