---
phase: 95-overlay-appearance-duration-indicator-and-preview
reviewed: 2026-12-01T00:54:13Z
depth: deep
files_reviewed: 5
files_reviewed_list:
  - CDMTab.lua
  - MergeMode.lua
  - ProcOverlays.lua
  - scripts/migrate-dryrun.js
  - scripts/overlay-art-check.js
findings:
  critical: 0
  warning: 5
  info: 6
  total: 11
status: issues_found
---

# Phase 95: Code Review Report

**Reviewed:** 2026-12-01T00:54:13Z
**Depth:** deep
**Files Reviewed:** 5
**Status:** issues_found

## Summary

Scope: `git diff 82adb00..HEAD` for ProcOverlays.lua, CDMTab.lua, MergeMode.lua, scripts/migrate-dryrun.js and scripts/overlay-art-check.js, plus their call sites in MergeReanchor.lua, Display.lua and the TOC. Checked against Blizzard's `CooldownViewer.lua`, `CooldownViewerItemData.lua` and `Blizzard_ColorPickerFrame/Mainline/ColorPickerFrame.lua` on `live`, and against `tools/TBTProbe/ProcProbe.lua`.

What I verified and found correct:
- **Upvalue order.** Every new file-local in ProcOverlays.lua is declared above its readers: `presentNow` moved to the top, the drain state sits above `DrainTick`/`PollTick`/`RemoveOverlay`, and `APPEARANCE_FIELDS` reads `PARTS`, `ART_BY_ID`, `INDICATOR_STORED`, `IsFinite` and `Clamp01`, all declared earlier. In CDMTab.lua, `OverlayEditField`, `SetupRadioMenu`, `touchedKeys` and `fieldById` all come before their users. The TOC loads ProcOverlays.lua before CDMTab.xml, so the file-scope `ipairs(ns.OVERLAY_ART/POSITIONS/INDICATORS)` in CDMTab.lua is safe.
- **CDM rules.** The drain reads `item.cooldownID` and `item.auraDataCached` only, and the shade StatusBar is a child of TBT's own art frame. The PROC-11 path in MergeMode.lua only leaves an entry out of the published list. The frame then goes back to its viewer through the existing `FlushMergedPlacement` → `ReleaseItem` path. Nothing new calls a method on, writes a field on, or reparents a CDM frame.
- **Saved data.** `SetOverlayAppearance` validates every listed key before it writes any of them, and the dialog passes only touched keys, so an untouched Save writes nothing. No default is stamped on a record. caseO in migrate-dryrun.js holds.
- **Hot path.** `DrainTick` and the new edge loop in `PollTick` allocate nothing. The drain OnUpdate runs only while `drainCount > 0`.
- **Preview lifecycle.** Preview ends on `CooldownViewerSettings.OnHide` and on the CDMTab watcher's `StopPreview` backstop. `RefreshOverlays` then re-applies the art, and the next poll hides any overlay whose aura is not up. Nothing leaks.

No blocker. The main issue is the refresh detection: it fires on every CDM `RefreshData`, not only on a real refresh (WR-01). The hide-buff option also reaches Essential/Utility cooldown icons (WR-03).

## Warnings

### WR-01: t0 restarts on every CDM data refresh, not only on a real re-proc

**File:** `ProcOverlays.lua:491-496`
**Issue:** The drain restarts `t0` whenever `item.auraDataCached` is a different table from the last one it saw. The CDM swaps that table on every `RefreshData`, not only when the aura is refreshed. `RefreshData` always calls `RefreshAuraInstance` → `GetAuraData` (`CooldownViewerItemData.lua:769-783`), which assigns `self.auraDataCached = auraData` unconditionally. `auraData` comes from `C_UnitAuras.GetUnitAuras`, which returns new tables, cached for one `GetTime()` frame at most. `SetAuraInstanceInfo` then skips its own reset because the instance ID has not changed, but the field has already been replaced.

`RefreshData` runs on all of these:
- `OnUnitAuraUpdatedEvent` for the item's own aura. That includes a stack being consumed, which leaves `expirationTime` unchanged.
- A full aura update (`isFullUpdate` → `RefreshLayout`).
- `RefreshActiveFramesForTargetChange`.
- `COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED`.
- A matching `SPELL_UPDATE_COOLDOWN` on Essential/Utility items.
- Every `RefreshLayout`, for example when the CDM settings window opens.

Each one resets the shade to empty, so it starts draining the remaining time from scratch. Spending one stack of a 2-stack proc makes the indicator jump back to full while the real time left has not moved. The probe never restarted `t0` this way (ProcProbe.lua sets `t0` once at show), so this path was never validated.
**Fix:** Restart only on evidence of a new aura. When the instance ID is readable, compare it. When the expiration is readable, compare it. When both are secret, keep `t0`:
```lua
-- state: instanceByKey[key], expByKey[key]
local inst = item.auraInstanceID
local exp = cached.expirationTime
local restart = false
if not issecretvalue(inst) and inst ~= instanceByKey[key] then
    restart = instanceByKey[key] ~= nil
    instanceByKey[key] = inst
end
if not issecretvalue(exp) and exp ~= expByKey[key] then
    restart = restart or (expByKey[key] ~= nil and exp > expByKey[key])
    expByKey[key] = exp
end
if restart then startByKey[key] = now end
```
Clear both maps everywhere `cachedByKey` is cleared today.

### WR-02: Secret `SetMinMaxValues` is unguarded and runs at 25 Hz; retail is unproven and min can exceed max

**File:** `ProcOverlays.lua:498-511`
**Issue:** `shade:SetMinMaxValues(startByKey[key], expiration)` passes a possibly-secret expiration straight to the C setter, with no `pcall`. The only proof that it accepts a secret is the Forever probe, and the probe itself wrapped the call in `pcall` (ProcProbe.lua:394). Phase 94's review (WR-01) already notes that the combat probes were not run on retail. If retail rejects a secret here, `DrainTick` throws 25 times a second for every drained overlay for the whole fight.

There is a second case. In combat the `noDuration` check is skipped because the expiration is secret. A permanent aura (`expirationTime == 0`, which the CDM treats as active, `CooldownViewerItemData.lua:751`) or a stale cached table then reaches `SetMinMaxValues(t0, 0)` with min > max.
**Fix:** Guard the call. On failure, hide the shade for this show and stop calling it:
```lua
local ok = pcall(shade.SetMinMaxValues, shade, startByKey[key], expiration)
if ok then
    shade:SetValue(now)
else
    shade:Hide() -- and mark the key so the tick skips it until the next ShowOverlayArt
end
```
To avoid a `pcall` on every tick, call it only when `t0` or the cached table changed and keep only `SetValue(now)` per tick.

### WR-03: "Hide the buff's icon or bar" also hides Essential/Utility cooldown icons

**File:** `ProcOverlays.lua:799-820, 1110-1117`; `MergeMode.lua:670-677`
**Issue:** The resolve walks all four viewers. A single overlay claims every cooldownID whose info matches it (`cooldownIDToKey[cooldownID] = key` for each unclaimed ID), and the match includes `linkedSpellIDs`. An Essential or Utility cooldown that lists the proc's aura among its linked spells therefore maps to the same overlay as the BuffIcon or BuffBar entry, and so does a cooldown whose spell ID equals the buff's. `IsCooldownIDHiddenByOverlay` answers true for all of them, and `RefreshMergeShownSlots` asks it for every container, Essential and Utility included. With the box ticked, the player loses the ability's cooldown icon from TBT's Essential/Utility display too. The control says "Hide the buff's icon or bar", and PROC-11 scopes the option to the buff's item.
**Fix:** Apply the hide in the buff containers only:
```lua
-- MergeMode.lua
local buffContainer = def.cdmCategoryName == "TrackedBuff" or def.cdmCategoryName == "TrackedBar"
if not previewing and buffContainer and ns.IsCooldownIDHiddenByOverlay then
```
Alternatively, record during resolve which viewer index each cooldownID came from (i >= 3 means a buff viewer) and answer only for those IDs.

### WR-04: A "no duration" read hides the shade for the rest of the show, refreshes and preview included

**File:** `ProcOverlays.lua:499-509, 518-526`
**Issue:** When a readable `expiration` is 0 or `<= t0`, the tick calls `shade:Hide()`. Both the real branch and the preview branch only touch shades that pass `shade:IsShown()`, and only `ApplyShade` (from `ShowOverlayArt`) ever shows the shade again. Three cases follow:
- One out-of-combat tick that sees a stale or permanent cached aura leaves the indicator dark, even after a later refresh brings a real duration. WR-01 makes those re-reads frequent.
- An overlay whose real aura was permanent while the CDM window was open never shows the preview drain after the aura drops. `wanted` stays true under preview, so `ShowOverlayArt` is not called again.
- Hiding can happen out of combat only (the check needs a readable value), so the same aura drains in combat (WR-02) and goes dark out of combat.
**Fix:** Do not use visibility as the "drain wanted" state. Keep a per-frame flag set by `ApplyShade` (`frame.shadeWanted = indicator ~= nil`), test that flag in the tick, and use `shade:SetShown(not noDuration)` so a later valid read or the preview branch can show it again.

### WR-05: The colour picker drops the user's final choice when it equals the opening colour

**File:** `CDMTab.lua:2418-2432`
**Issue:** `swatchFunc` ignores any callback whose RGB is within 0.0001 of the colour the picker opened with. The purpose is to skip the call Blizzard makes from `SetupColorPickerAndShow` → `ColorPicker:SetColorRGB` → `OnColorSelect`. The filter cannot tell that call from a real one, though. Suppose a user moves to red and then back to the opening colour, for example by typing `ffffff` in the hex box for an art row with no default colour, or by dragging back exactly. The last callback is ignored, and so is the one `OnOkay` makes. `state.value` stays red and `touched` stays true, so Save writes a colour the picker is not showing.
**Fix:** Suppress only the callbacks fired during setup:
```lua
state.settingUp = true
ColorPickerFrame:SetupColorPickerAndShow({ ... })
state.settingUp = false
-- swatchFunc:
if not Live() or state.settingUp then return end
```

## Info

### IN-01: A real proc that starts during preview plays no sound and no fade-in

**File:** `ProcOverlays.lua:923-931`
**Issue:** While previewing, every active overlay is already in `shownKeys`, so when the real aura arrives `ShowOverlayArt` is not called: no `PlaySound`, no `animIn`. Closing the window keeps the art up silently. This is acceptable while configuring, but a player who tests a proc with the CDM window open hears nothing.
**Fix:** On the not-present → present edge in `PollTick`, if the key was shown by preview only, call `ShowOverlayArt(key)` (not silent) once.

### IN-02: Mirrored-half shade texcoords may be overwritten by the StatusBar

**File:** `ProcOverlays.lua:452-460`
**Issue:** `fill:SetTexCoord` is set once in `ApplyShade`. A StatusBar normally rewrites its fill texture's texcoords on every `SetValue` to crop it. If it does, the flipped half (Right, RightOutside, Bottom) draws its shade unflipped. The SUMMARY records this as RESEARCH A2. It is noted here because it would show only on complex positions.
**Fix:** Verify in Phase 102. If it fails, use the documented fallback: hide the shade on the flipped half.

### IN-03: Overlay colour logic duplicated in CDMTab.lua

**File:** `CDMTab.lua:2225-2250`
**Issue:** `ValidOverlayColor` and `OverlayArtDefaultColor` re-implement ProcOverlays.lua's `ValidUnit`/`ns:OverlayColor` and its art-row lookup (a linear scan instead of `ART_BY_ID`). This duplication was introduced by this milestone, so the cleanup-phase mandate covers it.
**Fix:** Use `ns:OverlayArt({ art = id }).defaultColor` and `ns:OverlayColor`, or expose one `ns:OverlayArtDefaultColor(id)` from ProcOverlays.lua.

### IN-04: `ClosePicker` can hide a colour picker another owner opened

**File:** `CDMTab.lua:2386-2392`
**Issue:** `pickerOpen` is cleared only by `ClosePicker`, not when the picker closes through Okay or Cancel. If another panel later opens `ColorPickerFrame`, the next reset, prefill or dialog hide here calls `ColorPickerFrame:Hide()` on that panel's picker, and the hide calls no `cancelFunc`.
**Fix:** Clear `pickerOpen` in `cancelFunc` and on the Okay path, or compare `ColorPickerFrame.swatchFunc` with this field's own function before hiding.

### IN-05: Clicking Save while the picker is open saves the previous colour

**File:** `CDMTab.lua:2434-2442`
**Issue:** Blizzard's picker treats any `GLOBAL_MOUSE_DOWN` outside itself as Cancel (`ColorPickerFrame.lua` `OnEvent`). Clicking the dialog's Save with the picker still open therefore runs `cancelFunc` first, which restores the prior colour, and only then saves. This is Blizzard's behaviour, but it can surprise a user.
**Fix:** Leave it, or note it in the field's tooltip ("click Okay in the picker first").

### IN-06: caseO checks the plain record through the pre-migration map reference

**File:** `scripts/migrate-dryrun.js:1610`
**Issue:** `plain` comes from `ov`, the `overlays` map captured before `migrate`. If a migration ever replaced `db.overlays` with a new table, the "plain overlay stamped" assertion would test the old object and pass vacuously.
**Fix:** `const plain = db.get('overlays').get('userOverlay:11213');`

---

_Reviewed: 2026-12-01T00:54:13Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: deep_
