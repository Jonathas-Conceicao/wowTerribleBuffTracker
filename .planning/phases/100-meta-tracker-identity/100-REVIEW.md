---
phase: 100-meta-tracker-identity
reviewed: 2026-12-01T00:00:00Z
depth: standard
files_reviewed: 6
files_reviewed_list:
  - BuffEngine.lua
  - CDMTab.lua
  - CLAUDE.md
  - Core.lua
  - Display.lua
  - scripts/meta-identity-check.js
findings:
  critical: 0
  warning: 5
  info: 2
  total: 7
status: issues_found
---

# Phase 100: Code Review Report

**Reviewed:** 2026-12-01
**Depth:** standard (diff 61f832b..HEAD)
**Files Reviewed:** 6
**Status:** issues_found

## Narrative Findings (AI reviewer)

## Summary

I checked the meta predicate (`ns.META_KINDS` / `ns:IsMetaKey`), the banner lifecycle on pooled CDM tiles, the shared meta tooltip (`ns:ShowMetaTrackerTooltip` with `AppendBlizzardBody` / `MetaTrackerName`), the TOOL-01 extraction into `ns:AddSpellIDLines`, and the static checker.

These parts hold up:
- **Secret values.** Every API string or number is screened with `issecretvalue` before any compare or concatenation.
- **TOOL-01 extraction.** It preserves output byte for byte.
- **ID lines.** No duplicate ID lines: the `C_TooltipInfo` fetch never runs the post-call, so the only ID lines come from the explicit `AddSpellIDLines`.
- **User-tracker tooltips.** They are unchanged. The added `key` and `metaKey` fields carry user keys, `IsMetaKey` returns false for them, and they fall through to the old path. No provider ever set `descriptionLines`, so removing it changes nothing.
- **Banner.** Every `Acquire()` site sets the banner after `item.spellID` is assigned, and the pool reset clears it.
- **Load order.** Core.lua loads before Display.lua, so the file-load tables can read `ns.META_KEY` and `ns.KIND`.

The defects are in the hand-built item and spell body, which replaced `SetItemByID` / `SetSpellByID` for every meta tracker. It regresses uncached items, it does a silent no-op where `C_TooltipInfo` is absent, and it renders lines differently from Blizzard. There is also one false comment, and the checker has gaps.

## Warnings

### WR-01: Uncached-item fallback is gone, and the comment claims it is shared

**File:** `CDMTab.lua:401-403`, `Display.lua:384-391, 459-462`
**Issue:**
- **What changed.** Before this phase, the item tile and on-screen metaItem icons called `ns:SetTooltipItem`, which uses `GameTooltip:SetItemByID`. That is a data-driven tooltip: when the item's data arrives later (`TOOLTIP_DATA_UPDATE`), Blizzard rebuilds it.
- **What happens now.** The meta path fetches `C_TooltipInfo.GetItemByID` once and copies the text into a hand-built tooltip. For an item the client has not cached yet:
  - the header reads `TBT Meta Tracker: Item 12345`, because `GetItemNameByID` returns nil;
  - the body is the placeholder data, or nothing;
  - the tooltip never refreshes while hovered.
- **The comment is false.** The new comment at CDMTab.lua:401-402 says the helper "shares the uncached fallback". It does not: `ns:SetTooltipItem` is no longer on this path at all.

**Fix:** For an uncached item, call `C_Item.RequestLoadItemDataByID(itemID)` and re-run `ShowMetaTrackerTooltip` on `ITEM_DATA_LOAD_RESULT` / `GET_ITEM_INFO_RECEIVED` while `GameTooltip:IsOwned(frame)`. Alternatively, render with `SetItemByID` and then overwrite line 1 (`GameTooltipTextLeft1:SetText(header)`). At minimum, correct the comment:
```lua
-- A metaItem key is always a meta tracker: the shared meta helper builds the header and
-- appends the item body from C_TooltipInfo (no SetItemByID, so no uncached refresh).
```

### WR-02: Meta tooltips silently lose the whole Blizzard body where `C_TooltipInfo` is absent

**File:** `Display.lua:459-467`
**Issue:**
- `AppendBlizzardBody` returns without doing anything when `C_TooltipInfo` (or its getter) is missing.
- Before this phase, meta tooltips used `GameTooltip:SetSpellByID` / `SetItemByID`, which exist on every flavour.
- So on any client without `C_TooltipInfo`, every meta tooltip shrinks to the header plus one grey line: no spell description and no item stats. Retail is unaffected, but Forever is at risk.
- Both summaries defer this check ("body omitted silently if not"), so whether Forever has the API is still unknown. The fail-safe should keep today's content rather than drop it.

**Fix:** Fall back to the old setter when the API is missing, and keep the TBT header by rewriting line 1:
```lua
if itemID then
	if tooltipInfo and tooltipInfo.GetItemByID then
		AppendBlizzardBody(tooltipInfo.GetItemByID, itemID)
	else
		ns:SetTooltipItem(itemID) -- then GameTooltipTextLeft1:SetText(header) + one-liner via AddLine
	end
```
Or restructure as: setter first, then `GameTooltipTextLeft1:SetText("TBT Meta Tracker: " .. name)`, then `AddLine(oneLiner)`. This variant also needs the ID-line logic to rely on the post-call again.

### WR-03: `AppendBlizzardBody` renders lines differently from Blizzard

**File:** `Display.lua:422-434`
**Issue:**
- **Ignored fields.** The loop forces `wrap = true` on every single line and `false` on every double line. It ignores `lineData.wrapText` and `lineData.leftOffset`, which `TooltipDataHandlerMixin:AddLineDataText` honours (Blizzard_SharedXMLGame/Tooltip/TooltipDataHandler.lua:338-350).
- **Width.** Short lines such as "Instant" or "Requires Level N" no longer help set the tooltip width, so the wrapped description can render at a different width than Blizzard's own tooltip.
- **Line pre/post-calls are skipped.**
  - SellPrice lines lose their money frame.
  - Socket lines lose their textures.
  - Recolouring rules such as GemSocketEnchantment do not apply.
  - A line that Blizzard's rules would consume can appear as stray text.

**Fix:** Honour the data's own flags, and skip line types that only a processor renders:
```lua
local wrap = line.wrapText or false
...
GameTooltip:AddLine(left, lr, lg, lb, wrap)
```
For full fidelity, prefer the setter-plus-header-rewrite approach from WR-02.

### WR-04: `ApplyTileBanner` sits inside the `PlaceSuggestedKeyTile` doc comment

**File:** `CDMTab.lua:1135-1144`
**Issue:**
- The new function was inserted between the first line of the comment block ("One tile per Suggested key, used by the class-buff tiles (Reminders tab, Phase 57.4) and the") and its continuation ("Forever proc tiles (Overlays tab, Phase 96)...").
- **Effect on ApplyTileBanner.** Its leading comment now starts with an unrelated half-sentence.
- **Effect on PlaceSuggestedKeyTile.** Its doc starts mid-sentence.
- The verifier flagged this too.

**Fix:** Move the `ApplyTileBanner` definition and its one-line comment above line 1135, so the four-line `PlaceSuggestedKeyTile` comment is contiguous again:
```lua
-- Tiles are pooled, so the banner is written on every assignment; meta-ness comes from the key's kind.
local function ApplyTileBanner(item)
	item.Banner:SetShown(ns:IsMetaKey(item.spellID))
end

-- One tile per Suggested key, used by the class-buff tiles (Reminders tab, Phase 57.4) and the
-- Forever proc tiles (Overlays tab, Phase 96). ...
local function PlaceSuggestedKeyTile(section, key, slot)
```

### WR-05: `meta-identity-check.js` does not prove the ordering that matters, and `funcBody` does not do what its comment says

**File:** `scripts/meta-identity-check.js:72-78, 124-128`
**Issue:**
- **R2 misses the ordering.** R2 only requires `ApplyTileBanner(item)` somewhere within 2500 characters after each `Acquire()`. It does not check that the call comes after `item.spellID = ...`.
- **Why the ordering matters.** The pool reset sets `frame.spellID = nil` (CDMTab.lua:1082). A call placed before the assignment would always hide the banner, including on meta tiles, and the checker would still pass. Today every site has the right order, but the invariant the checker exists to guard is not actually checked.
- **`funcBody` stops early.** Its comment says it reads "up to the next line that is exactly `end`". The regex `/\n[ \t]*end[ \t]*(\n|$)/` accepts indented `end`, so it stops at the first nested block's `end`. R3's `CreateIconFrame ... banner:Hide()` check only passes because no indented `end` comes before the banner code. Adding an `if ... end` earlier in `CreateIconFrame` would make the check fail for the wrong reason.

**Fix:**
- In the R2 span, require `item.spellID =` (or `item.spellID=`) before `ApplyTileBanner(item)`, and add a selftest case with the order swapped.
- Make `funcBody` match an unindented `end` only: `/\nend[ \t]*(\n|$)/`. Lua functions declared at the top level close with a column-0 `end`.

## Info

### IN-01: Stale doc comments around the tooltip helpers

**File:** `Display.lua:325-331, 334-337`
**Issue:**
- The `ShowBuffTooltip` block comment still says "Uniform: no type-discriminating branches (DISP-01)". The function now opens with a meta branch.
- The same comment still says CDMTab passes `extraLines`. CDMTab no longer does.
- The `ns:SetTooltipItem` comment says it is shared with "the CDM tab's item tiles". Those tiles now go through `ShowMetaTrackerTooltip`; its remaining callers are user-path item procs and the dialog item preview.

**Fix:** Update both comments to match the new routing.

### IN-02: An over-long, unwrapped comment line in `CreateIconFrame`

**File:** `CDMTab.lua:320-322`
**Issue:** The rewrite left line 321 at about 125 columns, while the neighbouring lines wrap near 100. StyLua does not reflow comments.

**Fix:** Re-wrap the three lines by hand.

---

_Reviewed: 2026-12-01_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
