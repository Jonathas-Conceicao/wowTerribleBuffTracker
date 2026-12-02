---
phase: 97-forever-stack-counter
plan: 01
subsystem: merge-mode
tags: [forever, merge-mode, stacks, secret-values]
requires: [MergeReanchor placement engine, MergeMode deferred shown-slot pass]
provides: [TBT-owned stack counter on Forever Merge Mode buff icons and buff bar icons, ns:RefreshMergedStacks]
affects: [MergeReanchor.lua, MergeMode.lua]
tech-stack:
  added: []
  patterns: [weak side tables keyed by CDM item frame, TBT-owned sibling frame anchored to the hidden cell, reference compare on auraDataCached]
key-files:
  created: []
  modified: [MergeReanchor.lua, MergeMode.lua]
decisions:
  - "A stack frame whose cell moved to another container is hidden and replaced by a new one, never reparented (the plan's gate forbids SetParent in code lines, and the frame's scale is relative to its own container)"
  - "Strata falls back to HIGH when GetFrameStrata is secret or not a string; frame level is left at default when GetFrameLevel is unreadable"
metrics:
  duration: ~15 min
  completed: 2026-11-30
  tasks: 2
  files: 2
requirements: [STACK-01, STACK-02, STACK-03]
---

# Phase 97 Plan 01: Forever Stack Counter Summary

On Forever, in Merge Mode only, each placed CDM buff icon and buff bar icon now has a stack number. It is a TBT-owned FontString on a frame that is a child of the TBT container and anchored to the hidden cell. The text is `SetText(itemFrame.auraDataCached.applications)` passed straight through. A reference compare on `auraDataCached`, run from the deferred shown-slot pass, re-sets it. Retail never creates a stack frame.

## Tasks

| # | Task | Commit |
|---|------|--------|
| 1 | Stack frame lifecycle (UpdateStack, PlaceStack, ReleaseItem hide, PlaceItem Forever call, header) | 2026bbf |
| 2 | ns:RefreshMergedStacks + MergeMode wiring, stylua, gates, deploy | da9e346 |

## Gate results

**Pre-edit (against the source before this plan):**
- Positive gates FAILED for the right reason. `local function PlaceStack` count 0, `stackFrameOf[itemFrame]` count 0, order gate exit 1, strings gate exit 1, header `auraDataCached` exit 1, `function ns:RefreshMergedStacks` count 0, `pcall(ns.RefreshMergedStacks, ns)` count 0, body gate exit 1. None of the strings existed yet.
- Regression gates PASSED: no SetParent, no applications/apps operators, no itemFrame field write, no CRCRLF, aura-read-gate and `--selftest` green, both files `i/lf w/crlf`.

**Post-edit:** T1-OK and T2-OK. Counts: PlaceStack 1, `stackFrameOf[itemFrame]` 4, RefreshMergedStacks 1/1. All regression gates still pass. `aura-read-gate.js` reports PASS, `--selftest` reports 30/30 PASS, and the gate script was not modified. `git ls-files --eol` shows `i/lf w/crlf` for both files, with no CRCRLF.

**Tooling:** `stylua .` ran with exit 0 after each task. `install.bat` deployed 37 files to the retail, ptr, beta, forever and classic_era folders with no error (version v0.5.8-72-gda9e346-dev).

## Deviations from Plan

**1. [Rule 1 - Correctness] Container change retires the stack frame instead of reparenting it**
- **Found during:** Task 1
- **Issue:** The plan creates the frame once under `cell:GetParent()`. A pooled item frame later placed on a cell in a different container would then keep a frame parented to the old container, so its scale (`cell:GetScale() * cellHeight / height`, which is relative to the parent) and its visibility would be wrong. A `SetParent` on TBT's own frame would fix it, but the plan's gate forbids any `SetParent(` in code lines.
- **Fix:** When `f:GetParent() ~= cell:GetParent()`, the old frame is hidden and a new one is created under the new container. This allocates only when a frame moves between containers, which is rare. A container move already re-places the frame, so this never runs per frame.
- **Commit:** 2026bbf

**2. Minor:** The icon size guard also requires `w < math.huge` and `type(w) == "number"`, which goes slightly past the plan's "non-secret and > 0".

## Human verification (deferred to Phase 102)

None of these block this plan. All are in-game checks.

- (a) On Forever, in Merge Mode, with a stacking buff in combat: the number shows and follows stack gains and losses with no lag. If it lags, the fallback is a throttled 0.1 s poll gated on Forever + Merge Mode + an existing stack frame (research Pitfall 6 / A1). It was not built here.
- (b) The number is readable over the icon art (strata, A2). Its anchor matches the CDM's on icons and bar icons (A3/A4).
- (c) Turning Merge Mode off removes every number.
- (d) A buff hidden by PROC-11 shows no number.
- (e) A bar set to name-only content (barContent 2) shows no number.
- (f) On retail there is no TBT number, and the CDM's own stack text is unchanged.
- (g) No Lua error and no taint (`/console taintLog`).

## Known Stubs

None.

## Self-Check: PASSED
- MergeReanchor.lua and MergeMode.lua were modified. Commits 2026bbf and da9e346 are in `git log`.
