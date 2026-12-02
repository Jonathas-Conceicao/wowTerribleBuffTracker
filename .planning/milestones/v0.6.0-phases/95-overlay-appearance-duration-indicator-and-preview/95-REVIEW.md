---
phase: 95-overlay-appearance-duration-indicator-and-preview
reviewed: 2026-12-01T01:00:47Z
depth: deep
iteration: 2
files_reviewed: 5
files_reviewed_list:
  - CDMTab.lua
  - MergeMode.lua
  - ProcOverlays.lua
  - scripts/migrate-dryrun.js
  - scripts/overlay-art-check.js
findings:
  critical: 0
  warning: 0
  info: 8
  total: 8
status: clean
---

# Phase 95: Code Review Report (iteration 2)

**Reviewed:** 2026-12-01T01:00:47Z
**Depth:** deep
**Files Reviewed:** 5
**Status:** clean (no Critical or Warning; Info items carried forward)

## Summary

This pass re-reviews the five fix commits (80922a6, 0bd5fdd, 865c257, a718985, 21861be) against iteration 1's WR-01..05. It also re-checks `git diff 82adb00..HEAD` for the files in scope. The Blizzard reference is `ColorPickerFrame.lua` (Mainline) on `live`.

Each fix checked:
- **WR-01 (fixed).** A new `auraDataCached` table no longer restarts t0 on its own. t0 restarts only when a readable `auraInstanceID` differs from the last readable one, or when a readable `expirationTime` is later than the last readable one. Both reads are guarded by `issecretvalue`, and only non-secret values are stored in `instanceByKey`/`expByKey`. A stack consumed (same expiration, same instance) no longer resets the shade. Both maps are cleared on both presence edges (ProcOverlays.lua:959-980) and in `RemoveOverlay` (1126-1129). One remaining gap, the stale comparison across a secret window, is listed as IN-07.
- **WR-02 (fixed).** `SetMinMaxValues` now runs as `pcall(shade.SetMinMaxValues, shade, t0, expiration)` with no closure. It runs only when `rangeByKey[key] ~= cached`. `rangeByKey` is reset in every place where t0 or the shade's range can change: a new table (same tick as a restart), `ShowOverlayArt` (after `ApplyShade` sets 0..1), the preview branch (0..PREVIEW_LOOP) and both presence edges. A same-table tick only calls `SetValue(now)`. A rejection sets `shadeFailed[key]`, which hides the shade until the next show. The tick allocates nothing. The case of a secret expiration of 0 is still unverified and is kept as IN-08.
- **WR-04 (fixed).** `ApplyShade` sets `frame.shadeWanted` on TBT's own art frame, never on a CDM frame. The unused half clears it in `ShowOverlayArt`. Both drain branches now test the flag instead of `shade:IsShown()`. A no-duration read hides the shade only while that table is current, because `noDuration` is recomputed each tick from the same table and t0. A later valid table, or the preview branch, shows the shade again.
- **WR-03 (fixed).** `RefreshMergeShownSlots` asks `IsCooldownIDHiddenByOverlay` only when `def.cdmCategoryName` is `TrackedBuff` or `TrackedBar`. These names match Core.lua:55/68. A cooldownID belongs to a single CDM category, so Essential/Utility entries are always published. The overlay's presence reads in ProcOverlays.lua are unchanged.
- **WR-05 (fixed).** The per-open `changed` flag suppresses only callbacks that match the opening colour until the first callback that differs. `SetupColorPickerAndShow` → `HexBox:OnColorSelect`/`SetColorRGB` → `OnColorSelect` → `swatchFunc` is still filtered. After the user moves off the opening colour, a return to it is saved, including the `OnOkay` → `swatchFunc()` call. Cancel still restores `priorValue`/`priorTouched`.

Project bug classes re-checked:
- Upvalue order holds: `instanceByKey`, `expByKey`, `rangeByKey` and `shadeFailed` are declared at ProcOverlays.lua:409-412, above `DrainTick`, `ShowOverlayArt`, `PollTick` and `RemoveOverlay`.
- No new field write, mixin call or SetParent on a CDM frame: the drain still only reads `cooldownID`, `auraInstanceID` and `auraDataCached`.
- No secret value is compared, concatenated or used in arithmetic.
- No allocation per tick.
- No saved data is written by these fixes.

## Info

### IN-01: A real proc that starts during preview plays no sound and no fade-in (carried)

**File:** `ProcOverlays.lua:986-996`
**Issue:** While previewing, every overlay in the active section is already in `shownKeys`. When the real aura arrives, `ShowOverlayArt` is not called, so there is no `PlaySound` and no `animIn`.
**Fix:** On the not-present → present edge in `PollTick`, if the key was shown by preview only, call `ShowOverlayArt(key)` once, not silent.

### IN-02: Mirrored-half shade texcoords may be overwritten by the StatusBar (carried)

**File:** `ProcOverlays.lua:462-469`
**Issue:** `fill:SetTexCoord` is set once in `ApplyShade`. If the StatusBar rewrites the fill's texcoords on `SetValue`, the flipped half draws its shade unflipped (RESEARCH A2).
**Fix:** Verify in Phase 102. If it fails, use the documented fallback and hide the shade on the flipped half.

### IN-03: Overlay colour logic duplicated in CDMTab.lua (carried)

**File:** `CDMTab.lua:2225-2250`
**Issue:** `ValidOverlayColor` and `OverlayArtDefaultColor` re-implement ProcOverlays.lua's `ValidUnit`/`ns:OverlayColor` and the art-row lookup. The cleanup-phase mandate covers this, because the milestone introduced it.
**Fix:** Expose `ns:OverlayArtDefaultColor(id)` from ProcOverlays.lua and reuse `ns:OverlayColor`.

### IN-04: `ClosePicker` can hide a colour picker another owner opened (carried)

**File:** `CDMTab.lua:2390-2396, 2410`
**Issue:** `pickerOpen` is cleared only by `ClosePicker`, not on Okay or Cancel. A later reset, prefill or dialog hide can then `Hide()` another panel's picker without calling that panel's `cancelFunc`.
**Fix:** Clear `pickerOpen` in `cancelFunc` and on the Okay path, or check `ColorPickerFrame.swatchFunc` against this field's own function before hiding.

### IN-05: Clicking Save while the picker is open saves the previous colour (carried)

**File:** `CDMTab.lua:2445-2452`
**Issue:** Blizzard's picker treats a `GLOBAL_MOUSE_DOWN` outside itself as Cancel (`ColorPickerFrame.lua:76-80`). Save therefore runs after `cancelFunc` has restored the prior colour.
**Fix:** Leave it, or say so in the field's tooltip.

### IN-06: caseO checks the plain record through the pre-migration map reference (carried)

**File:** `scripts/migrate-dryrun.js:1610`
**Issue:** `plain` is read from `ov`, which was captured before `migrate`. If a migration replaced `db.overlays`, the assertion would pass vacuously.
**Fix:** `const plain = db.get('overlays').get('userOverlay:11213');`

### IN-07: A refresh hidden behind secret values is caught late, at the next readable table

**File:** `ProcOverlays.lua:507-524`
**Issue:** `instanceByKey`/`expByKey` keep the last value that was readable. Suppose the aura is refreshed while both signals are secret (in combat): that refresh is missed, as documented. The next readable table then shows a later expiration than the stored one, and t0 restarts at that moment, not at the time of the real refresh. Until the aura ends, the shade shows less elapsed time than has actually passed. This is milder than the residual the fixer documented (no restart at all), and it corrects itself on the next proc.
**Fix:** None needed now. Add it to the Phase 102 in-game check together with the WR-01 residual. If a readable signal turns out to exist in combat on either client, the gap disappears.

### IN-08: A secret expiration of 0 reaches the range setter as min > max (carried from WR-02 residual)

**File:** `ProcOverlays.lua:529-551`
**Issue:** In combat, `noDuration` cannot be computed for a secret expiration. A permanent aura (`expirationTime == 0`) is therefore passed as `SetMinMaxValues(t0, 0)`. If the C setter accepts this without an error, `pcall` does not catch it, and how the shade draws in that case is unverified.
**Fix:** Verify in Phase 102. If it draws wrongly, hide the shade when the CDM item's own duration-object path reports no duration, or accept it as a known limitation for permanent procs.

---

_Reviewed: 2026-12-01T01:00:47Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: deep_
