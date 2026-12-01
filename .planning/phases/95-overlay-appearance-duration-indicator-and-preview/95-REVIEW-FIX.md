---
phase: 95-overlay-appearance-duration-indicator-and-preview
fixed_at: 2026-11-30T12:00:00Z
review_path: .planning/phases/95-overlay-appearance-duration-indicator-and-preview/95-REVIEW.md
iteration: 1
findings_in_scope: 5
fixed: 5
skipped: 0
status: all_fixed
---

# Phase 95: Code Review Fix Report

**Fixed at:** 2026-11-30T12:00:00Z
**Source review:** .planning/phases/95-overlay-appearance-duration-indicator-and-preview/95-REVIEW.md
**Iteration:** 1

**Summary:**
- Findings in scope: 5 (WR-01..05; scope critical_warning, IN-01..06 not in scope)
- Fixed: 5
- Skipped: 0

Checks after the fixes: `stylua .` (no changes), `git ls-files --eol` on ProcOverlays.lua,
MergeMode.lua and CDMTab.lua (i/lf w/crlf), `grep -c $'\r\r'` = 0 on each,
`node scripts/aura-read-gate.js` PASS, `node scripts/overlay-art-check.js` PASS,
`node scripts/migrate-dryrun.js --selftest` PASS (15 cases), deployed with `scripts/install.bat`.
None of this was run in game. WR-01, WR-02 and WR-04 change the drain logic, WR-03 changes the
publish filter and WR-05 changes the picker filter, so all five need in-game verification.

## Fixed Issues

### WR-01: t0 restarts on every CDM data refresh, not only on a real re-proc

**Files modified:** `ProcOverlays.lua`
**Commit:** 80922a6
**Status:** fixed: requires human verification (logic change)
**Applied fix:** A new `auraDataCached` table no longer restarts t0 on its own. When the table
changes, the drain reads `item.auraInstanceID` and `cached.expirationTime`, and only when
`issecretvalue()` says each is readable. t0 restarts when a readable instance ID differs from the
last readable one, or when a readable expiration is later than the last readable one. Two new
maps, `instanceByKey` and `expByKey`, hold only non-secret values. They are cleared everywhere
`cachedByKey` is: both presence edges and `RemoveOverlay`. When both signals are secret, t0 is
kept.
**Phase 102 check (residual limitation):** in combat on a client where the instance ID and the
expiration are both secret, a real refresh of the same aura (re-proc while it is still up) is not
detected. The shade keeps draining from the first t0, so it shows the full bar early and stays
full until the aura ends. Verify on both clients whether either signal is readable in combat
there.

### WR-02: Secret `SetMinMaxValues` is unguarded and runs at 25 Hz

**Files modified:** `ProcOverlays.lua`
**Commit:** 0bd5fdd
**Status:** fixed: requires human verification (logic change)
**Applied fix:** The range is now set as `pcall(shade.SetMinMaxValues, shade, t0, expiration)`,
with no closure. It runs only when the range is stale: `rangeByKey[key]` differs from the current
`auraDataCached` table. That happens after a new table, a show (`ApplyShade` resets the range), a
preview tick or a presence edge. Each tick otherwise calls only `SetValue(now)`. If the setter
rejects the range, the shade hides for that show (WR-04 made this the `shadeFailed` flag, cleared
on the next show).
**Not covered:** a secret expiration of 0 (a permanent aura in combat) cannot be compared, so if
the C setter accepts min > max without an error, the shade's drawing in that case is still
unverified (Phase 102).

### WR-03: "Hide the buff's icon or bar" also hides Essential/Utility cooldown icons

**Files modified:** `MergeMode.lua`
**Commit:** a718985
**Applied fix:** `RefreshMergeShownSlots` asks `ns:IsCooldownIDHiddenByOverlay` only for the
buff containers (`cdmCategoryName` is `TrackedBuff` or `TrackedBar`). Essential and Utility
entries that share the overlay's spell, or list it among their linked spells, stay published.
ProcOverlays.lua's resolve is unchanged, so the overlay's presence reads still work.

### WR-04: A "no duration" read hides the shade for the rest of the show

**Files modified:** `ProcOverlays.lua`
**Commit:** 865c257
**Status:** fixed: requires human verification (logic change)
**Applied fix:** `ApplyShade` sets `frame.shadeWanted` (a field on TBT's own art frame, never on a
CDM frame), and `ShowOverlayArt` clears it on the unused half of a simple position. Both drain
branches now test `shadeWanted` instead of `shade:IsShown()`. The real branch hides the shade
only while a no-duration read lasts, or after a rejected range (`shadeFailed[key]`, reset on each
show, presence edge and `RemoveOverlay`). Otherwise it shows the shade and sets the value. The
preview branch shows the shade on every loop.

### WR-05: The colour picker drops the user's final choice when it equals the opening colour

**Files modified:** `CDMTab.lua`
**Commit:** 21861be
**Status:** fixed: requires human verification (logic change)
**Applied fix:** I did not use the suggested `settingUp` flag around `SetupColorPickerAndShow`.
It works only if Blizzard's `OnColorSelect` fires synchronously inside `SetColorRGB`. If the
callback ever arrives after the call returns, the flag misses it, and the opening colour would be
marked touched. Instead, each picker open has a local `changed` flag. The opening-colour filter
applies only until the picker reports a different colour. After that, every callback is taken as
a choice, including a return to the opening colour. `OnOkay` also counts. An open with no change
still writes nothing.

---

_Fixed: 2026-11-30T12:00:00Z_
_Fixer: Claude (gsd-code-fixer)_
_Iteration: 1_
