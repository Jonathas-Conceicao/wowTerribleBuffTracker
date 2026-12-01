---
phase: 96-forever-suggested-procs
reviewed: 2026-12-01T01:44:06Z
depth: standard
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
  warning: 1
  info: 2
  total: 3
status: issues_found
---

# Phase 96: Code Review Report

**Reviewed:** 2026-12-01T01:44:06Z
**Depth:** standard
**Files Reviewed:** 6
**Status:** issues_found

## Summary

Reviewed the phase diff `a2b232e..b81b7c2` for the six source files: the new `metaOverlay` kind, the
ProcRow table and the row-default accessors, the Suggested listing, placement by drag and by right-click,
the edit dialog generalised to both overlay kinds, and the three scripts.

The project rules hold in the new code:
- No CDM frame is touched beyond what was already there.
- `UnitClass`'s token is checked with `issecretvalue` before it is compared.
- Every new file-local is declared above its callers: `PROC_ROWS`/`PROC_ROW_BY_SPELLID` above `ProcRowForKey`, `ProcRowForKey` above the accessors, `CommitSuggestedOverlayDrop` above `EndDrag`'s assignment, and `RefreshAfterOverlayChange` above `CreateIconFrame`.
- Typed input still creates only `userOverlay` (`OpenForAdd`, `ns:AddOverlay`), and only `ns:AddSuggestedOverlay` creates `metaOverlay`.
- The record stays bare, and row defaults are applied when the record is read, never saved into it.
- Every caller of the appearance accessors now passes the key.
- The disabled Spell ID box skips validation, so editing an existing overlay is not refused as a duplicate.

`node scripts/overlay-art-check.js` passes on the repo (13 rows, 12 files, 14 proc rows, 12 sourceless). Its `--selftest` passes 23 cases, and `node scripts/migrate-dryrun.js --selftest` passes 16 cases.

One real behaviour defect: the phase newly lets the same spell be both a `userOverlay` and a
`metaOverlay`. The CDM resolver then picks one of them in `pairs` order, so a placed suggested proc may never draw. There are also two minor info items.

## Warnings

### WR-01: A placed suggested proc can be silently shadowed by a typed overlay for the same spell, and which one wins depends on `pairs` order

**File:** `ProcOverlays.lua:1169-1170`, `ProcOverlays.lua:1266-1292`, `CDMTab.lua:2840-2845`, `ProcOverlays.lua:972-983`
**Issue:** Phase 96 adds a second key for the same spell (`metaOverlay:<id>` next to `userOverlay:<id>`), but nothing in the phase checks for overlap between the two:
- `ns:ProcSuggestionKeys` hides a row only when `overlays[row.key]` (the meta key) exists. A typed `userOverlay` for the same spell does not hide the suggestion.
- `ns:AddSuggestedOverlay` does not refuse a spell that already has a `userOverlay`.
- The Spell ID validate (`CDMTab.lua:2842`) and `ns:AddOverlay` check only `userOverlay:<id>`, so typing a spell that is already a placed `metaOverlay` is accepted.

`ns:ResolveOverlayCooldownIDs` then walks `pairs(overlays)` and gives the CDM item to the first match, marking every later match shadowed. That loop includes Not Displayed records ("Every overlay is matched, Not Displayed ones too"). `pairs` order over string keys is not defined, so the active overlay can lose the CDM item to the other overlay for the same spell, even when that other overlay sits in Not Displayed. In that case the overlay in the Overlays section never draws and its tile turns red.

This is likely in practice. The tester plays a mage, and fixtures O and P (`scripts/migrate-dryrun.js:1562`, `:1627`) both carry `userOverlay:11213`, the typed Clearcasting overlay from the Phase 94/95 probe. That same spell is now offered in Suggested as `metaOverlay:11213` (`ProcOverlays.lua:215`). Placing it gives two overlays for one CDM item, and which one draws can differ from one resolve to the next.
**Fix:** Treat a spell as taken whichever overlay kind holds it. A small helper on `ns` (cross-file, so not a file-local) is enough:
```lua
-- ProcOverlays.lua, above ns:ProcSuggestionKeys
function ns:OverlaySpellTaken(spellID)
	local overlays = ns.db and ns.db.overlays
	return overlays ~= nil
		and (overlays[ns:TrackerKey(ns.KIND.USER_OVERLAY, spellID)] ~= nil
			or overlays[ns:TrackerKey(ns.KIND.META_OVERLAY, spellID)] ~= nil)
end
```
Use it in `ns:ProcSuggestionKeys` (`if row.class == classToken and not ns:OverlaySpellTaken(row.spellID) then`; the two `TrackerKey` concatenations only run on the tab's refresh path). Use it in `ns:AddSuggestedOverlay` for a new record, and in `ns:AddOverlay` and the Spell ID validate (`return false, "Already an overlay for this spell"`). If coexistence is meant to stay, as fixture P currently encodes, then at least stop a Not Displayed record from claiming the CDM item before an active one. Match the `section == ns.OVERLAY_SECTION_KEY` records in a first pass and the hidden ones in a second pass, so the result does not depend on `pairs` order.

## Info

### IN-01: A meta overlay's unset colour ignores the chosen art, and Reset no longer means "the art's default"

**File:** `ProcOverlays.lua:260-272`, `CDMTab.lua:2381-2382`, `CDMTab.lua:2505-2510`
**Issue:** `ns:OverlayDefaultColor` returns the ProcRow colour for any meta key that has a row, whichever art is selected. Two effects follow:
- If the user switches a placed proc to the Placeholder art (`WHITE8X8`, `defaultAlpha = 0.35`), it draws as a translucent white rectangle instead of the placeholder's gold, which differs from a userOverlay with the same art.
- The Colour field's header comment still says "Reset to the art's default", but for a meta overlay Reset goes back to the row colour. For example, the Priest row's 32,192,255 tint stays after the art is changed.

If keeping the proc tint across art changes is intended, this is only a documentation gap.
**Fix:** Either use the row colour only while the resolved art is still the row's art (`if row and artID == row.art then return row.r, row.g, row.b end`), or update the comment at `CDMTab.lua:2381-2382` to say "Reset to the proc's default colour (meta overlay) or the art's default".

### IN-02: Clearcasting's row keys on the talent ID while every other row keys on the buff ID; the Suggested tile shows the talent

**File:** `ProcOverlays.lua:215-228`
**Issue:** The Clearcasting row was switched from the buff ID 12536 to the talent ID 11213, because the mage probe saw the CDM item track 11213. No other row with a known talent/buff split got the same treatment:
- Omen of Clarity: row 16870, talent 16864
- Nature's Grace: row 16886, talent 16880
- Martyrdom: row 27828, talent 14531
- Remorseless Attacks: row 14143, talent 14144
- Elemental Focus: row 16246, talent 16164
- Maelstrom Weapon: row 408505, talent 408498
- Nightfall: row 17941, talent 18094
- Decimation: row 440873, talent 440870

These rows only match if the CDM item lists the buff in `linkedSpellIDs`. That was proven for Missile Barrage but not for Clearcasting, which is why its row changed. Separately, because the key's spell is 11213, the Suggested tile and its tooltip show the talent's name and icon (Arcane Concentration) rather than Clearcasting. All of these rows are marked "(unverified in game)", so this is a known risk rather than a proven fault.
**Fix:** Record in FOREVER-PROCS.md which ID each row is expected to match, talent or buff, and why. When community reports arrive, apply the Clearcasting correction to any row that turns out to be untracked. Optionally give ProcRow a separate display spell ID for the tile icon and tooltip.

---

_Reviewed: 2026-12-01T01:44:06Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
