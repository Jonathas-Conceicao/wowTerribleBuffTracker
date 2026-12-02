---
phase: 96-forever-suggested-procs
plan: 02
subsystem: tracker-keys
tags: [overlay, kinds, migration]
requires: []
provides: [ns.KIND.META_OVERLAY, ns:IsOverlayKind, ns:IsMetaOverlayKey, ns:IsOverlayKey (both kinds), ns:OverlayKeySpellID (both kinds)]
key-files:
  created: []
  modified: [Core.lua, scripts/migrate-dryrun.js]
metrics:
  completed: 2026-11-30
---

# Phase 96 Plan 02: metaOverlay kind Summary

`ns.KIND.META_OVERLAY = "metaOverlay"` joins the kind table (the existing loop builds its prefix,
pattern and KNOWN_KINDS entry). `ns:IsOverlayKey` and `ns:OverlayKeySpellID` accept both overlay
kinds; `ns:IsOverlayKind` and `ns:IsMetaOverlayKey` are new for sites that tell them apart.
META_OVERLAY stays out of ns:SpellKeySpellID, REMINDER_KINDS and BUFF_LIKE_KINDS; no migration or
seed code changed (comments only). migrate-dryrun.js mirrors the kind and case P proves meta
records survive two logins untouched.

## Commits
- a092b14: Core.lua kind, helpers, kind-scheme and seed comments (Task 1)
- 1ece591: migrate-dryrun.js mirror + FIXTURE_P / caseP (Task 2)

## Deviations from Plan
- Fixture P uses `metaOverlay:11213` (and `userOverlay:11213`) instead of 12536, matching the
  orchestrator's Clearcasting correction (the shipped Clearcasting row matches on 11213; see
  96-01-SUMMARY). Same assertions, including the exact bare-record string.
- caseP's trackedBuffs leak check tests for any `*Overlay:` key rather than one named key.

## Self-Check: PASSED
- `SELFTEST PASS (16 cases)`; all Task 1 grep gates pass; aura-read-gate PASS; Core.lua w/crlf, no CRCRLF.
