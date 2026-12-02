---
phase: 94-overlays-tab-and-custom-overlays
reviewed: 2026-12-01T00:14:05Z
depth: deep
files_reviewed: 6
files_reviewed_list:
  - ProcOverlays.lua
  - Core.lua
  - CDMTab.lua
  - CDMTab.xml
  - TerribleBuffTracker.toc
  - scripts/migrate-dryrun.js
findings:
  critical: 0
  warning: 3
  info: 6
  total: 9
status: issues_found
---

# Phase 94: Code Review Report

**Reviewed:** 2026-12-01T00:14:05Z
**Depth:** deep
**Files Reviewed:** 6
**Status:** issues_found

## Summary

Scope: `git diff d5f35fb..HEAD` for ProcOverlays.lua (new), Core.lua, CDMTab.lua, CDMTab.xml, the TOC and scripts/migrate-dryrun.js. Checked against Blizzard's `SpellActivationOverlay.lua/.xml`, `Pools.lua` and `Blizzard_SettingsDefinitions_Frame/Combat.lua` on `live`.

What I verified and found correct:
- **Upvalue order.** Every file-local in ProcOverlays.lua and in the new CDMTab.lua helpers is declared above its callers. Cross-file calls go through `ns`.
- **CDM rules.** The only accesses on a CDM frame are reads of `viewer.itemFramePool`, `item.cooldownID` and `item.auraInstanceID`. No method call, field write or SetParent touches a CDM frame. `CreateFramePool`'s `EnumerateActive` is `pairs(activeObjects)`, so the 10 Hz poll allocates nothing in steady state.
- **SpellActivationOverlayTemplate.** The animOut `OnFinished` calls `overlay:GetParent():ReleaseOverlay(overlay)`. That lands on `TBTProcOverlayFrame:ReleaseOverlay`, which exists. The stop/resume handling of animOut and pulse matches Blizzard's `ShowOverlay`/`HideOverlays`, and also fixes Blizzard's own paused-pulse case.
- **Section model and drag.** The overlay drag/drop, the right-click menu and the add dialog are fenced off from every tracker path. The dialog's hidden fields are not read, so nothing is written for them. The tracker kinds' dialogs behave as before.
- **Saved data.** The `overlays` seed in Core.lua and its mirror in migrate-dryrun.js match and are idempotent. A typed ID is stored as typed.

No blocker found. The three warnings are about robustness of the presence engine on a client where it was never run (retail) and about the opacity setting.

## Warnings

### WR-01: Cooldown info is indexed without the codebase's `canaccesstable` guard

**File:** `ProcOverlays.lua:315-332, 372-373`
**Issue:** `ResolveOverlayCooldownIDs` accepts `info` on `type(info) == "table"` alone, then indexes `info.spellID`, `info.linkedSpellIDs` and `#linked` in `InfoMatches`, outside the `pcall`. MergeMode.lua reads the same API's result through `ns:CanReadTable(info)` (BuffEngine.lua:23, `type(t) == "table" and canaccesstable(t)`) because a restricted table can be type-checked but not indexed. The "readable in combat" proof (PROC-STACKS-PROBE.md) is Forever-only, and line 60 of the probe says "Retail: none of the above has been run there". If retail returns an inaccessible table, every resolve throws from the OnUpdate. `resolveDirty` is cleared at line 352 before the throw, `overlayCDMTracked` and `cooldownIDToKey` are already wiped, and any unseen cooldownID re-dirties the cache. The result would be repeated Lua errors at up to 10 Hz with every overlay dark.
**Fix:**
```lua
local ok, info = pcall(getInfo, cooldownID)
if ok and ns:CanReadTable(info) then
-- and in InfoMatches:
local linked = info.linkedSpellIDs
if ns:CanReadTable(linked) then
```

### WR-02: A resolve in combat can destroy a good mapping and never heal

**File:** `ProcOverlays.lua:351-387, 609-616, 438-441`
**Issue:** A resolve wipes `cooldownIDToKey` and `overlayCDMTracked`, then rebuilds them. It also marks every walked cooldownID as seen, whether it matched or not. It can be triggered in combat: `COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED` and `SPELLS_CHANGED` fire on spell overrides (common proc mechanics), and the unseen-ID path can trigger it at any time. A resolve can run while a spell field is secret or the table is unreadable (WR-01), or during the window before the CDM has rebuilt its pool after a spec change. In either case the overlay's cooldownID is recorded as seen but unmatched. The self-heal at line 438 never fires for it again, and nothing re-dirties the cache on `PLAYER_REGEN_ENABLED`. The overlay then stays dark until an unrelated CDM event. Each of these in-combat resolves also allocates one info table per cooldownID.
**Fix:** Do not resolve while restricted. Keep `resolveDirty = true` and return when `InCombatLockdown()` (or the aura-restriction state) holds, and register `PLAYER_REGEN_ENABLED` to call `ns:MarkOverlayResolveDirty()`. Alternatively, leave a cooldownID out of `seenCooldownIDs` when its info was unreadable or any of its fields was secret, so the next tick retries it.

### WR-03: The opacity CVar makes overlays invisible exactly when a retail player turned Blizzard's alerts off, while the sound still plays

**File:** `ProcOverlays.lua:115-130, 236-241`
**Issue:** The comment says `displaySpellActivationOverlays` is deliberately not honoured, so that a player who turned Blizzard's procs off still gets TBT's. On retail, though, the only Settings UI control for alerts is the "Spell Alert Opacity" slider, and its callback runs `SetCVar("displaySpellActivationOverlays", value > 0)` (`Blizzard_SettingsDefinitions_Frame/Combat.lua:167-171`). So "off" in the UI means opacity 0. `OverlayOpacity()` returns 0, `TBTProcOverlayFrame` is drawn at alpha 0, and the overlay is invisible. `ShowOverlayArt` still plays `UI_POWER_AURA_GENERIC` on every proc, and the poll keeps running. The stated intent is not met, and the player hears a sound with nothing on screen.
**Fix:** Pick one behaviour and make it consistent:
- Treat opacity 0 as "use 1" (TBT keeps drawing).
- Or honour it fully: skip both draw and `PlaySound` when `OverlayOpacity() == 0`.

Then rewrite the comment at lines 115-116 to describe what actually happens.

## Info

### IN-01: Removed CDM entries leave a stale "tracked" tile until the next dirty event

**File:** `ProcOverlays.lua:438-441, 609-651`
**Issue:** The self-heal only detects cooldownIDs that appear. When an entry disappears from the pools without one of the listed events, `overlayCDMTracked` keeps the key, so the tile shows no warning and the tooltip lacks "Not tracked". The same applies when a resolve runs before a delayed CDM relayout. Presence itself stays correct, because no item means not present.
**Fix:** During the presence walk, count how many seen cooldownIDs are still active, and mark the cache dirty when that count drops. Or mark it dirty on `CooldownViewerSettings.OnShow` / when the TBT panel opens on the Overlays tab.

### IN-02: A tile refresh skipped mid-drag is lost when the drop is cancelled

**File:** `ProcOverlays.lua:391-400`; `CDMTab.lua:858-864, 964-966`
**Issue:** The resolve updates `previousTracked`, then skips `RefreshTBTSections` because a drag OnUpdate is set. If that drag ends with no target, `CommitOverlayDrop` returns early with no refresh, and so does the non-overlay cancel path. `TrackedSetChanged()` never sees the change again, so the tint and tooltip stay stale until the next tab switch or edit.
**Fix:** When the refresh is skipped, set `resolveDirty = true` (or a `tileRefreshPending` flag) so the next tick retries it. Or have `EndDrag` refresh on a cancel when a flag is set.

### IN-03: The comment "Never the buff preview timers" is false

**File:** `CDMTab.lua:291-296`; also `ProcOverlays.lua:399`
**Issue:** `ns:RefreshTBTSections()` ends with `if ns.configOpen then ns:StartAllPreviewTimers() end`. Every overlay change, and every poll-driven tile refresh, therefore restarts all buff preview timers while the CDM window is open. This is cosmetic: the preview timers restart, nothing else changes.
**Fix:** Correct the comment, or split out a refresh of the sections that skips the preview restart for overlay-only changes.

### IN-04: First-match-wins depends on `pairs` order

**File:** `ProcOverlays.lua:374-380`
**Issue:** When two overlays match one CDM item, the winner is whichever `pairs(overlays)` yields first. That order can change after an add or remove, so the drawn overlay and the warned tile can swap.
**Fix:** Iterate the keys in a stable order: a sorted scratch list, or the lowest `layoutOrder`/key wins.

### IN-05: The untracked tooltip always shows the "another overlay" line

**File:** `CDMTab.lua:361-365`
**Issue:** The grey "Or another overlay already uses its Cooldown Manager entry" line appears even when no other overlay exists. The tooltip also comes from `ns:ShowBuffTooltip`, whose TOOL-01 path can add the aura-secrecy line that the dialog deliberately hides for overlays (`CDMTab.lua:2440-2443`).
**Fix:** Record the losing key in the resolve (e.g. `overlayShadowedBy[key] = winnerKey`) and show the second line only for those keys.

### IN-06: Wasted work and unread code

**File:** `CDMTab.lua:1157-1164`; `ProcOverlays.lua:32-45, 268-270`
**Issue:**
- Under the Overlays tab, every hidden container section also runs `PlaceOverlayTiles`, which means a `CollectOverlayKeys` pass and a sort per container, for zero tiles.
- `ns.OVERLAY_POSITIONS` and `ns:IsOverlayArtShown` have no reader yet. They are deliberately kept for Phase 95.

**Fix:** Gate on `IsSectionActive(def)` (or on `def.key == OVERLAY_SECTION_KEY or def.key == "hidden"`) before calling `PlaceOverlayTiles`. The milestone cleanup phase should check the two Phase 95 hooks.

---

_Reviewed: 2026-12-01T00:14:05Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: deep_
