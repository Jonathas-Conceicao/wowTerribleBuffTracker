---
phase: 96-forever-suggested-procs
reviewed: 2026-11-30T23:30:00Z
depth: standard
iteration: 2
files_reviewed: 6
files_reviewed_list:
  - CDMTab.lua
  - Core.lua
  - ProcOverlays.lua
  - scripts/migrate-dryrun.js
  - scripts/overlay-art-check.js
  - scripts/png2blp.js
findings:
  critical: 0
  warning: 0
  info: 2
  total: 2
status: issues_found
---

# Phase 96: Code Review Report (iteration 2)

**Reviewed:** 2026-11-30T23:30:00Z
**Depth:** standard
**Files Reviewed:** 6
**Status:** issues_found (info only; no Critical or Warning findings remain)

## Summary

This pass re-checks the fix for WR-01 from iteration 1 (commit `2fbffe3`, `ns:OverlaySpellTaken`). It also re-checks the whole phase diff `a2b232e..HEAD` (excluding `.planning`) for any Critical or Warning issue not already reported.

**WR-01 is resolved.** `ns:OverlaySpellTaken(spellID)` returns true when either `userOverlay:<id>` or `metaOverlay:<id>` exists. All four places that can create a new overlay now use it:
- `ns:ProcSuggestionKeys` (`ProcOverlays.lua:1186`): Suggested hides a proc whose spell is already an overlay of either kind, whether it sits in Overlays or in Not Displayed.
- `ns:AddOverlay` (`ProcOverlays.lua:1262`): typing a spell that is already a placed proc is refused.
- `ns:AddSuggestedOverlay` (`ProcOverlays.lua:1299`): placing a proc whose spell is already a typed overlay is refused.
- The Spell ID validate (`CDMTab.lua:2842`): the dialog shows "Already an overlay for this spell".

No other code creates an overlay key. `ns:TrackerKey(USER_OVERLAY, ...)` is minted only in `ns:AddOverlay`, and `META_OVERLAY` keys only in the ProcRow table and `ns:AddSuggestedOverlay`. No migration produces either kind.

Regression checks:
- **Moving an already-placed suggested proc:** `AddSuggestedOverlay` still checks `if overlays[key]` first and moves the record with `SetOverlaySection` before the new taken-check runs. A stale tile for a proc that is already placed therefore moves it rather than refusing it.
- **Edit dialog:** the Spell ID field is greyed in overlay edit mode (`enabled = NotItemOrOverlayEditField`, `CDMTab.lua:2801`). `ValidateAll` skips fields with `enabled == false` (`CDMTab.lua:3663`), so the stricter check cannot refuse editing an existing overlay as its own duplicate.
- **Refusal handling at the callers:**
  - Right-click (`CDMTab.lua:482`) ignores the return value but still calls `RefreshAfterOverlayChange`, so the stale tile disappears.
  - Drag (`CDMTab.lua:920`) returns early on `false`. The only write before that is `RenumberOverlaySection(result)`, which keeps the existing order (renumbers 1..N in tile order), so nothing user-visible changes.
- **Upvalue-order trap:** the helper is on `ns`, not a file-local, and CDMTab.lua calls it. It uses only `ns.db`, `ns:TrackerKey` and `ns.KIND`. `HIDDEN_SECTION` and `PROC_ROW_BY_SPELLID` are still declared above `ns:AddSuggestedOverlay`.
- **Secret values:** every `spellID` passed to the helper is a plain number:
  - `GetNumber()` from the edit box
  - `ns:AddOverlay`'s value, which already passed `issecretvalue`
  - a constant from a ProcRow
  - the result of `ns:OverlayKeySpellID` parsing a saved key

  So the concatenation in `TrackerKey` is safe. `UnitClass`'s token is still checked with `issecretvalue` before it is compared.

`node scripts/overlay-art-check.js` passes (13 rows, 12 files, 14 proc rows, 12 sourceless), and `node scripts/migrate-dryrun.js --selftest` passes (16 cases).

Residual note, not a finding: the fix guards new records only. A save that already holds both `userOverlay:<id>` and `metaOverlay:<id>` still resolves in `pairs` order. `metaOverlay` is new in this unreleased milestone, so such a pair can only exist in dev or test data (for example fixture P in `scripts/migrate-dryrun.js:1625-1627`). No shipped save can contain one, so this is not raised as a Warning.

The rest of the phase diff introduced no new Critical or Warning issues. IN-01 and IN-02 from iteration 1 are still valid and are kept below. Their line references are unchanged, because `2fbffe3` only touched `ProcOverlays.lua` from line 1152 onward and did not change the line count of `CDMTab.lua`.

## Info

### IN-01: A meta overlay's unset colour ignores the chosen art, and Reset no longer means "the art's default"

**File:** `ProcOverlays.lua:260-272`, `CDMTab.lua:2381-2382`, `CDMTab.lua:2505-2510`
**Issue:** `ns:OverlayDefaultColor` returns the ProcRow colour for any meta key that has a row, whichever art is selected. Two effects follow:
- If the user switches a placed proc to the Placeholder art (`WHITE8X8`, `defaultAlpha = 0.35`), it draws as a translucent white rectangle instead of the placeholder's gold. A userOverlay with the same art draws in gold.
- The Colour field's header comment still says "Reset to the art's default", but for a meta overlay Reset goes back to the row colour. For example, the Priest row's 32,192,255 tint stays after the art is changed.

If keeping the proc tint across art changes is intended, this is only a documentation gap.
**Fix:** Either use the row colour only while the resolved art is still the row's art (`if row and artID == row.art then return row.r, row.g, row.b end`), or update the comment at `CDMTab.lua:2381-2382` to say "Reset to the proc's default colour (meta overlay) or the art's default".

### IN-02: Clearcasting's row keys on the talent ID while every other row keys on the buff ID; the Suggested tile shows the talent

**File:** `ProcOverlays.lua:215-228`
**Issue:** The Clearcasting row was switched from the buff ID 12536 to the talent ID 11213, because the mage probe saw the CDM item track 11213. No other row with a known talent/buff split got the same change:

| Row | Row ID (buff) | Talent ID |
|---|---|---|
| Omen of Clarity | 16870 | 16864 |
| Nature's Grace | 16886 | 16880 |
| Martyrdom | 27828 | 14531 |
| Remorseless Attacks | 14143 | 14144 |
| Elemental Focus | 16246 | 16164 |
| Maelstrom Weapon | 408505 | 408498 |
| Nightfall | 17941 | 18094 |
| Decimation | 440873 | 440870 |

These rows only match if the CDM item lists the buff in `linkedSpellIDs`. That was proven for Missile Barrage but not for Clearcasting, which is why its row changed. Separately, because the key's spell is 11213, the Suggested tile and its tooltip show the talent's name and icon (Arcane Concentration) instead of Clearcasting. All of these rows are marked "(unverified in game)", so this is a known risk rather than a proven fault.
**Fix:** Record in FOREVER-PROCS.md which ID each row is expected to match, talent or buff, and why. When community reports arrive, apply the Clearcasting correction to any row that turns out to be untracked. Optionally give ProcRow a separate display spell ID for the tile icon and tooltip.

---

_Reviewed: 2026-11-30T23:30:00Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
_Iteration: 2_
