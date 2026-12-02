---
phase: 95-overlay-appearance-duration-indicator-and-preview
verified: 2026-11-30T00:00:00Z
status: passed
score: 4/4 requirements verified in code (in-game behaviour pending)
gaps: []
human_verification:
  - test: "Edit an overlay (art, colour, size, position, indicator); relog"
    expected: "Change shows on screen, can be edited again, values survive logout/login; untouched controls write nothing"
    why_human: "In-game UI and SavedVariables round trip"
  - test: "Indicator down/up/left/right in combat on Forever and retail"
    expected: "Art drains in the named direction over the aura's real time; left/right/up directions and the mirrored half of Left+Right / Top+Bottom are inferred, not yet game-verified (code comments say so, RESEARCH A2/A3)"
    why_human: "No Lua runtime; secret-value path only provable live"
  - test: "Open/close the CDM settings window"
    expected: "Every overlay in the active section previews with a looping fake drain; closing removes them"
    why_human: "Visual"
  - test: "PROC-11 hideBuff in Merge Mode"
    expected: "Buff's icon/bar leaves TBT's display, overlay still fires, no taint/Lua error; no effect outside Merge Mode"
    why_human: "Taint and layout only observable in game"
---

# Phase 95 Verification

**Goal:** player shapes each overlay's look, sees remaining time, and can preview without a proc.
**Status:** human_needed (code complete; in-game checks deferred to Phase 102)

## Truths
| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | Art/colour/size/position set via the edit flow, persisted (SC1, PROC-04) | VERIFIED (code) | `ns.OVERLAY_ART` registry + `ns:OverlayArt/Color/Scale/Position` accessors resolve defaults at read time; `ns:SetOverlayAppearance` validates all first, writes only touched keys; CDMTab edit branch builds `touchedKeys` from `state.touched`. migrate-dryrun selftest: appearance fields survive two logins, none stamped |
| 2 | Drain in four directions with no secret arithmetic (SC2, PROC-05) | VERIFIED (code) | `DrainTick`: `SetMinMaxValues(t0, expiration)` + `SetValue(GetTime())`; `issecretvalue` guards before every compare; re-proc restarts t0 on `auraDataCached` reference change; `none` = no shade |
| 3 | Preview while CDM settings open, removed on close (SC3, PROC-07) | VERIFIED (code) | CDMTab StartPreview/StopPreview call `ns:SetOverlayPreview`; also OnHide callback; loop drain via `PREVIEW_LOOP`; silent (no sound); not in `ns.previewTimers` |
| 4 | PROC-11 hide buff icon/bar (optional) | VERIFIED (code) | `hideBuff` field; `ns:IsCooldownIDHiddenByOverlay` read by MergeMode publish pass, skipped while previewing; slot unpublished, no SetAlpha/SetParent/field write |

## Hard rules
- No CDM frame writes/mixin/SetParent: grep of diff finds none (SetParent/SetAlpha appear only in comments). Item frames are read by field only.
- File-local order trap: `PARTS`, `artFrames`, `previewing`, `cooldownIDToKey`, `SetDrainActive` are all declared above their first use; cross-file calls (`SetOverlayPreview`, `SetOverlayAppearance`, `IsCooldownIDHiddenByOverlay`) are on `ns` and nil-guarded where load order matters.
- One shared throttled OnUpdate (0.04 s), module tables wiped not reassigned, no per-tick allocation.
- No TBD/FIXME/XXX in the diff. CRLF intact (`git ls-files --eol` w/crlf).

## Scripts run
- `aura-read-gate.js`: PASS (1 read, 1 reader)
- `overlay-art-check.js`: PASS; `--selftest`: PASS (8 cases)
- `migrate-dryrun.js --selftest`: PASS (15 cases)

## Gaps
None. Warning: up/left/right fill directions and the mirrored-half StatusBar texcoord behaviour are unverified inference; fallback documented in code.

## Resolution (Phase 102, 2026-12-01)

The deferred in-game checks were run by the user in the Phase 102 testing pass. Results, changes made during testing and the items that ship untested are in `phases/102-testing-pass/102-VERIFICATION.md`.
