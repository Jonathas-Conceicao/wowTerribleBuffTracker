---
phase: 101-cleanup
reviewed: 2026-12-01T00:00:00Z
depth: deep
files_reviewed: 3
files_reviewed_list:
  - ProcOverlays.lua
  - CDMTab.lua
  - Core.lua
findings:
  critical: 0
  warning: 0
  info: 2
  total: 2
status: issues_found
---

# Phase 101: Code Review Report

**Reviewed:** 2026-12-01
**Depth:** deep
**Files Reviewed:** 3
**Status:** issues_found (info only)

## Summary

Scope: `git diff febb789..HEAD -- '*.lua' '*.xml' '*.toc' scripts` (commits 3a4590e, 4f485c1). I traced each change against the callers and callees it touches. No change alters behaviour, and I found no blocker or warning.

What I checked and found sound:

- **Upvalue order.** `PREVIEW_RANGE` (ProcOverlays.lua:511) is declared above `DrainTick` (:598). `ValidUnit` (:253) is declared above `ns:IsValidOverlayColor` (:258). CDMTab.lua reaches the validator through `ns`, which avoids the trap. `PlaceSuggestedKeyTile` (CDMTab.lua:1146) is declared above its new caller (:1268).
- **PREVIEW_RANGE sentinel.** The real-presence branch compares `rangeByKey[key] ~= cached` against an aura table, so the sentinel can never suppress a real range (:651). The presence edges in PollTick (:1078, :1090), `ShowOverlayArt` (:777) and `RemoveOverlay` (:1331) all reset the key to nil. `ApplyShade` is the only other caller of `SetMinMaxValues` on the shade (:592), and it runs only from `ShowOverlayArt`, which then clears the range. The sequences preview to proc, proc to preview, preview off/on and re-show after an edit all re-apply the correct range. When `HideOverlayArt` leaves the sentinel in place nothing breaks, because the drain is stopped and the next show clears it.
- **Colour validator.** It is the same predicate as both old copies. A non-table, a missing field, a non-number, a value outside 0..1 and NaN (`NaN >= 0` is false) are all rejected, just as before.
- **Potion family tile.** `GetDisplayInfoForKey(familyKey)` is unchanged. The fallback `ns:GetSpellIcon(ns:OverlayKeySpellID(familyKey))` gives `GetSpellIcon(nil)`, which is 134400 and matches the old literal. The section is still "suggested", the layoutIndex is the same slot, and the banner is still applied. Grey and count end in the same state, because the helper's clears are overridden right after.
- **PlaceOverlayTiles gate.** The only sections active under the Overlays tab are `overlays` (category "overlays"), `hidden` ("both") and `suggested` ("both"). See `IsSectionActive` (CDMTab.lua:142-143) and `SECTION_DEFS` (:109-123). `suggested` takes the earlier branch, so the gate removes passes only over inactive container sections. Even a hand-edited record in such a section drew a tile into a section that was never laid out or shown. The visible output is the same, which means the SUMMARY's Deviation 2 overstates the edge case.
- **Core.lua comment.** It is accurate. `RefreshPotionFamilies` returns at once on retail (Providers.lua:1837), and the item-data branch calls `ns:OnMetaTooltipItemData` on every client (Core.lua:2325).
- **Format and frame safety.** No comment sits inside an expression. None of the three files contains `\r\r`, and all show `i/lf w/crlf attr/text eol=crlf`. Nothing in the diff calls a Blizzard mixin method, writes a field on a CDM frame or calls SetParent. `ns:IsOverlayArtShown` has no remaining reference in Lua, XML or scripts.

## Info

### IN-01: PlaceSuggestedKeyTile header comment no longer lists all its callers

**File:** `CDMTab.lua:1141-1145`
**Issue:** The doc comment still reads "used by the class-buff tiles (Reminders tab, Phase 57.4) and the Forever proc tiles (Overlays tab, Phase 96)". Since 4f485c1 the helper also places the Forever potion family tiles (Cooldowns tab, Phase 98). Those are the only callers that override the cleared grey and count afterwards. A later edit to the helper's clears could miss that the family loop depends on them happening before its own writes.
**Fix:** Add the third caller to the comment, for example: "...the Forever proc tiles (Overlays tab, Phase 96) and the Forever potion family tiles (Cooldowns tab, Phase 98), which set grey and count after this returns."

### IN-02: The overlay section set is now duplicated as literals in CDMTab's gate

**File:** `CDMTab.lua:1250` (and `ProcOverlays.lua:1151`, `:1346`)
**Issue:** `overlayTileSection = def.key == ns.OVERLAY_SECTION_KEY or def.key == "hidden"` copies the rule that `ns:SetOverlaySection` / `ns:AddSuggestedOverlay` enforce through `HIDDEN_SECTION`. The new comment says so, but nothing ties the two together. If a third overlay section were ever allowed, its tiles would silently never draw. This does not affect behaviour today.
**Fix:** Optional. Expose the rule from ProcOverlays.lua and use it in both places:
```lua
-- ProcOverlays.lua, below HIDDEN_SECTION
function ns:IsOverlaySection(section)
	return section == ns.OVERLAY_SECTION_KEY or section == HIDDEN_SECTION
end
```
Then use `ns:IsOverlaySection(def.key)` in the CDMTab gate and in `SetOverlaySection`. Alternatively, leave the code as it is and accept the coupling, since the comment documents it.

---

_Reviewed: 2026-12-01_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: deep_
