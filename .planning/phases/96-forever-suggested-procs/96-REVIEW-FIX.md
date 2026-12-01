---
phase: 96-forever-suggested-procs
fixed_at: 2026-11-30T00:00:00Z
review_path: .planning/phases/96-forever-suggested-procs/96-REVIEW.md
iteration: 1
findings_in_scope: 1
fixed: 1
skipped: 0
status: all_fixed
---

# Phase 96: Code Review Fix Report

**Fixed at:** 2026-11-30
**Source review:** .planning/phases/96-forever-suggested-procs/96-REVIEW.md
**Iteration:** 1

**Summary:**
- Findings in scope: 1 (Critical + Warning; IN-01 and IN-02 are out of scope)
- Fixed: 1
- Skipped: 0

## Fixed Issues

### WR-01: A placed suggested proc can be silently shadowed by a typed overlay for the same spell, and which one wins depends on `pairs` order

**Files modified:** `ProcOverlays.lua`, `CDMTab.lua`
**Commit:** 2fbffe3
**Status:** fixed: requires human verification (logic change)
**Applied fix:** Added `ns:OverlaySpellTaken(spellID)` in ProcOverlays.lua, above `ns:ProcSuggestionKeys`. It lives on `ns`, not as a file-local, because CDMTab.lua calls it. It returns true when `userOverlay:<id>` or `metaOverlay:<id>` exists in `ns.db.overlays`. It is used in four places:
- `ns:ProcSuggestionKeys`: Suggested no longer lists a proc whose spell is already an overlay of either kind.
- `ns:AddSuggestedOverlay`: refuses to create a new metaOverlay record when the spell is already a userOverlay. The existing branch that moves an already-placed key from a stale tile is unchanged and runs first.
- `ns:AddOverlay`: refuses a typed spell that is already a placed metaOverlay, with "Already an overlay for this spell". It still creates only a userOverlay.
- CDMTab.lua Spell ID validate: same refusal and message, shown in the dialog.

Saved records are never deleted or rewritten. A user who already has both keys for one spell keeps both. The `pairs`-order resolve for such a pair is unchanged; the review's two-pass alternative was not applied. Both call sites of `ns:AddSuggestedOverlay` (the right-click menu and `CommitSuggestedOverlayDrop`) handle a `false` return. The drag path only renumbers the target section first, which is harmless.

**Verification:**
- `stylua .` exits 0, so both files parse.
- `git ls-files --eol` reports `i/lf w/crlf attr/text eol=crlf` for both files, the same as HEAD. CR count equals LF count and there is no CRCRLF.
- `node scripts/aura-read-gate.js`: PASS.
- `node scripts/overlay-art-check.js`: PASS (13 rows, 12 files, 14 proc rows, 12 sourceless). `--selftest`: PASS (23 cases).
- `node scripts/migrate-dryrun.js --selftest`: PASS (16 cases).
- `node scripts/reminders-doc-check.js`: PASS (144 Forever IDs, 15 retail IDs, 52 rows).

**Human check in game (Forever, mage):**
- With `userOverlay:11213` saved, Clearcasting does not appear in Suggested.
- With Clearcasting placed from Suggested, typing 11213 in Add Overlay is refused with "Already an overlay for this spell".

---

_Fixed: 2026-11-30_
_Fixer: Claude (gsd-code-fixer)_
_Iteration: 1_
