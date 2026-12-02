---
phase: 97-forever-stack-counter
fixed_at: 2026-11-30T00:00:00Z
review_path: .planning/phases/97-forever-stack-counter/97-REVIEW.md
iteration: 1
findings_in_scope: 4
fixed: 4
skipped: 0
status: all_fixed
---

# Phase 97: Code Review Fix Report

**Fixed at:** 2026-11-30
**Source review:** .planning/phases/97-forever-stack-counter/97-REVIEW.md
**Iteration:** 1

**Summary:**
- Findings in scope: 4 (CR-01, WR-01, WR-02, WR-03)
- Fixed: 4
- Skipped: 0
- IN-03 was optional and was not applied (see Notes)

## Fixed Issues

### CR-01: RefreshMergedStacks re-shows a stack frame PlaceStack deliberately hid

**Files modified:** `MergeReanchor.lua`
**Commit:** b568ee3
**Status:** fixed: requires human verification (logic change)
**Applied fix:** TBT's own stack frame now has an `active` field. Every hide path in `PlaceStack` (no
stack kind, such as a name-only bar, and an unusable cell scale) sets it to false, and so does
`ReleaseItem`. It is set to true just before `PlaceStack`'s final `UpdateStack`.
`ns:RefreshMergedStacks` refreshes only frames where `f.active` is true, so a deliberately hidden
number no longer comes back on an aura refresh.

### WR-01: Stack number ignores the container's Opacity setting

**Files modified:** `MergeReanchor.lua`
**Commit:** d6e87cb
**Applied fix:** After layering, `PlaceStack` sets `f:SetAlpha(settings and settings.alpha or 1)`.
This is the alpha the item frame gets from `ApplyMergedStyle`. A settings change bumps the
placement generation, which re-runs `PlaceStack`, so the alpha stays current.

### WR-02: ReleaseItem hides the stack frame only after RestoreBlizzardStyle, which can raise

**Files modified:** `MergeReanchor.lua`
**Commit:** 80d443d
**Applied fix:** The stack hide (`active = false`, `Hide()`, `stackSeen` cleared) now runs first in
`ReleaseItem`, right after the `placedOn` guard and before `CaptureBlizzardAnchor`. A raise in the
Blizzard re-anchor or restyle can no longer leave the number on screen after Merge Mode is turned
off.

### WR-03: The number does not follow the item frame's own visibility

**Files modified:** `MergeReanchor.lua`
**Commit:** 17c75f9
**Status:** fixed: requires human verification (logic change)
**Applied fix:** `UpdateStack` first reads `pcall(itemFrame.IsShown, itemFrame)`. This is a read-only
C getter, called without a closure, so it allocates nothing. When the read succeeds, is not secret
and is `false`, the stack frame hides and `stackSeen` is cleared. `active` is left as it is, so the
next refresh brings the number back once Blizzard shows the item frame again. When the answer cannot
be read, the code falls through to the existing aura checks.

## Notes

- IN-03 (per-frame pcall in `RefreshMergedStacks`) was not applied. Changing the call to
  `pcall(UpdateStack, itemFrame, f)` breaks the 97-01-PLAN Task 2 gate, which requires the
  literal `UpdateStack(itemFrame, f)` in that function's body. A wrapper that keeps the gate
  passing is not a trivial change.
- Verification after every fix:
  - `stylua .` ran.
  - The Task 1 and Task 2 gates from 97-01-PLAN.md printed T1-OK and T2-OK. These include
    `aura-read-gate.js` and its `--selftest`, which passed all 30 cases.
  - `git ls-files --eol` shows `i/lf w/crlf` for both files.
  - Both files have zero `\r\r\n` sequences.
- Deployed with `install.bat` as `v0.5.8-79-g17c75f9-dev` to the `_retail_`, `_ptr_`, `_beta_`,
  `_forever_` and `_classic_era_` folders.
- The work was committed directly on the current branch, as instructed, with no worktree.

---

_Fixed: 2026-11-30_
_Fixer: Claude (gsd-code-fixer)_
_Iteration: 1_
